import os
import numpy as np
import pandas as pd
import tensorflow as tf
import matplotlib.pyplot as plt
import seaborn as sns
from tensorflow.keras.preprocessing.image import ImageDataGenerator
from tensorflow.keras import layers, models, regularizers
from tensorflow.keras.callbacks import EarlyStopping, ModelCheckpoint, ReduceLROnPlateau
from sklearn.metrics import classification_report, confusion_matrix


DATA_PATH = "/kaggle/input/datasets/nawafalghamdi07/drivers-t/archive"
IMG_H, IMG_W = 260, 260
BATCH = 32
LR = 1e-3

#Dataset reading
try:
    df_train = pd.read_csv(os.path.join(DATA_PATH, 'train', '_classes.csv'))
    df_val   = pd.read_csv(os.path.join(DATA_PATH, 'valid', '_classes.csv'))
    df_test  = pd.read_csv(os.path.join(DATA_PATH, 'test',  '_classes.csv'))
except FileNotFoundError as e:
    raise SystemExit(f"CSV not found — check dataset path: {e}")

# Remove any leading space in Dataset
for df in [df_train, df_val, df_test]:
    df.columns = df.columns.str.strip()

img_col    = 'filename'
label_names = ['Mobile', 'Safe Driving', 'Sleep']

# prints dataset informations 
cnt = pd.DataFrame({
    'Class'  : label_names,
    'Train'  : df_train[label_names].sum().values.astype(int),
    'Val'    : df_val[label_names].sum().values.astype(int),
    'Test'   : df_test[label_names].sum().values.astype(int),
})
cnt['Total'] = cnt[['Train','Val','Test']].sum(axis=1)
print("=" * 60)
print("CLASS DISTRIBUTION")
print("=" * 60)
print(cnt.to_string(index=False))
print(f"\nDataset total: {cnt['Total'].sum()} images\n")

# training dynamic augmentation 
aug    = ImageDataGenerator(
    rescale=1./255, rotation_range=30,
    width_shift_range=0.2, height_shift_range=0.2,
    shear_range=0.2, zoom_range=0.2,
    horizontal_flip=True, fill_mode='nearest'
)
no_aug = ImageDataGenerator(rescale=1./255)

# class_mode='raw' since the CSV file contain binary numbers in lables values(No need for encoding or to use  class_mode='categorical')
gen_train = aug.flow_from_dataframe(
    df_train, directory=os.path.join(DATA_PATH, 'train'),
    x_col=img_col, y_col=label_names,
    target_size=(IMG_H, IMG_W), batch_size=BATCH,
    class_mode='raw', shuffle=True
)
gen_val = no_aug.flow_from_dataframe(
    df_val, directory=os.path.join(DATA_PATH, 'valid'),
    x_col=img_col, y_col=label_names,
    target_size=(IMG_H, IMG_W), batch_size=BATCH,
    class_mode='raw', shuffle=False
)
gen_test = no_aug.flow_from_dataframe(
    df_test, directory=os.path.join(DATA_PATH, 'test'),
    x_col=img_col, y_col=label_names,
    target_size=(IMG_H, IMG_W), batch_size=BATCH,
    class_mode='raw', shuffle=False
)

N_CLASSES = len(label_names)


def cnn(n_out):
    inp = layers.Input(shape=(IMG_H, IMG_W, 3))

    x = layers.Conv2D(32, 3, padding='same', use_bias=False,
                      kernel_regularizer=regularizers.l2(1e-4))(inp)
    x = layers.BatchNormalization()(x)
    x = layers.Activation('swish')(x)
    x = layers.MaxPooling2D(2)(x)

    # separable residual blocks
    def res(x, f, s=1):
        skip = x
        x = layers.SeparableConv2D(f, 3, strides=s, padding='same', use_bias=False,
                                   depthwise_regularizer=regularizers.l2(1e-4),
                                   pointwise_regularizer=regularizers.l2(1e-4))(x)
        x = layers.BatchNormalization()(x)
        x = layers.Activation('swish')(x)
        x = layers.SeparableConv2D(f, 3, padding='same', use_bias=False,
                                   depthwise_regularizer=regularizers.l2(1e-4),
                                   pointwise_regularizer=regularizers.l2(1e-4))(x)
        x = layers.BatchNormalization()(x)
        if s != 1 or skip.shape[-1] != f:
            skip = layers.Conv2D(f, 1, strides=s, padding='same', use_bias=False,
                                 kernel_regularizer=regularizers.l2(1e-4))(skip)
            skip = layers.BatchNormalization()(skip)
        x = layers.Add()([skip, x])
        x = layers.Activation('swish')(x)
        x = layers.SpatialDropout2D(0.1)(x)
        return x

    x = res(x,  64, s=2);  x = res(x,  64)
    x = res(x, 128, s=2);  x = res(x, 128)
    x = res(x, 256, s=2);  x = res(x, 256)

    x = layers.GlobalAveragePooling2D()(x)
    x = layers.Dense(128, activation='swish', kernel_regularizer=regularizers.l2(1e-4))(x)
    x = layers.BatchNormalization()(x)
    x = layers.Dropout(0.4)(x)
    out = layers.Dense(n_out, activation='softmax')(x)

    m = models.Model(inp, out)
    m.compile(
        optimizer=tf.keras.optimizers.Adam(learning_rate=LR),
        loss=tf.keras.losses.CategoricalCrossentropy(label_smoothing=0.1),
        metrics=['accuracy',
                 tf.keras.metrics.AUC(name='auc'),
                 tf.keras.metrics.Precision(name='precision'),
                 tf.keras.metrics.Recall(name='recall')]
    )
    return m


model = cnn(N_CLASSES)
model.summary()

# 100 epochs, and early stop is set to stop training if val_loss stops improving(overfit problem)
MAX_EPOCHS = 100

callbacks = [
    EarlyStopping(monitor='val_loss', patience=12,
                  restore_best_weights=True, verbose=1),
    ReduceLROnPlateau(monitor='val_loss', factor=0.5,
                     patience=4, min_lr=1e-6, verbose=1),
    ModelCheckpoint('best_custom_cnn_model.keras', monitor='val_loss',
                    save_best_only=True, verbose=1)
]

print("Training Starting")
history = model.fit(
    gen_train, epochs=MAX_EPOCHS,
    validation_data=gen_val,
    callbacks=callbacks
)


#to track training info to allow us to evaluate the model
hist = history.history
epochs = range(1, len(hist['loss']) + 1)

# Create  2*3 grid for metrics
fig, axes = plt.subplots(2, 3, figsize=(18, 10))
axes = axes.flatten()

# List of metrics to plot
metrics_to_plot = [
    ('loss', 'val_loss', 'Model Loss'),
    ('accuracy', 'val_accuracy', 'Accuracy'),
    ('auc', 'val_auc', 'AUC Score'),
    ('precision', 'val_precision', 'Precision'),
    ('recall', 'val_recall', 'Recall')
]

for i, (train_metric, val_metric, title) in enumerate(metrics_to_plot):
    axes[i].plot(epochs, hist[train_metric], label='Train', linewidth=2)
    axes[i].plot(epochs, hist[val_metric], label='Validation', linewidth=2, linestyle='--')
    axes[i].set_title(title, fontsize=14, fontweight='bold')
    axes[i].set_xlabel('Epochs')
    axes[i].set_ylabel('Score')
    axes[i].legend()

# to hide the 6th empty subplot (just for aesthetics)
axes[5].axis('off')

plt.tight_layout()
plt.show()

#Testset Evaluation
print("\nEvaluating on Test Set")

# Make predictions on the test generator
gen_test.reset()
test_predictions = model.predict(gen_test, verbose=1)

# Convert probabilities to actual dataset index (0,1, 2), we need this to make the probabilities of the predictions equals the same format as the actual dataset values
#for example probability of the prediction was [0.12 on class 1, 0.50 on class 2, 0.90 on class 3] and the format of actual class values (on the dataset) was [0,0,1]
#now argmax will take the index of the predictions which is 2 and the index in class value which is also 2 and then we make the comparisons ready for confusion matrix and for classification report to calculate fairly
predicted_class_indices = np.argmax(test_predictions, axis=1)
true_class_indices = np.argmax(df_test[label_names].values, axis=1)

# The classification report that calculates overrall Accuracy, Precision, Recall, and F1-Score
print("FINAL TEST SET CLASSIFICATION REPORT")

print(classification_report(true_class_indices, predicted_class_indices, target_names=label_names, digits=4))

# Plot the Confusion Matrix
plt.figure(figsize=(7, 6))
cm = confusion_matrix(true_class_indices, predicted_class_indices)
sns.heatmap(cm, annot=True, fmt='d', cmap='Blues', 
            xticklabels=label_names, yticklabels=label_names, annot_kws={"size": 12})
plt.title('Test Set Confusion Matrix', fontsize=15, fontweight='bold')
plt.ylabel('Actual Behavior', fontsize=12, fontweight='bold')
plt.xlabel('Predicted Behavior', fontsize=12, fontweight='bold')
plt.show()
