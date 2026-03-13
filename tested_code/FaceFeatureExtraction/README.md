# Face Feature Extraction

This module extracts the 1D power spectrum features from face images using the azimuthally averaged radial profile of the magnitude spectrum. These features are commonly used in frequency-domain deepfake detection.

## Prerequisites

Ensure you have the following Python libraries installed:
- `opencv-python`
- `numpy`
- `scipy`

You can install them via pip:
```bash
pip install opencv-python numpy scipy
```

## How to Use

### 1. Adding Images
Place the face images you want to extract features from in the `input_images` folder.
Supported formats: `.png`, `.jpg`, `.jpeg`, `.bmp`, `.PNG`

### 2. Extracting Features
Run the extraction script from this folder:

#### For all images in the `input_images` folder:
```bash
python extract_features.py
```

#### For a specific image:
```bash
python extract_features.py --image path/to/your/image.jpg
```

## Output
The script will output the processed features (a 300-dimensional vector normalized by the first component) for each image. You can extend `extract_features.py` to save these results to a `.pkl` or `.npy` file if you wish to use them for training or analysis.

## Core Logic
The feature extraction follows these steps:
1. **Grayscale Conversion**: Image is converted to grayscale.
2. **Center Cropping**: Only the central part of the image (often containing the face) is used.
3. **2D FFT**: The Fast Fourier Transform is applied to get the frequency representation.
4. **Magnitude Spectrum**: The log of the magnitude of the FFT coefficients is computed.
5. **Azimuthal Averaging**: The 2D magnitude spectrum is averaged radially to produce a 1D power spectrum.
6. **Interpolation**: The 1D spectrum is interpolated to a fixed length of 300 points for consistency.
7. **Normalization**: The feature vector is normalized by its first component.
