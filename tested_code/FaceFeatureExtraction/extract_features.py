import cv2
import numpy as np
import os
import radialProfile
from scipy.interpolate import griddata
import argparse

def extract_face_features(image_path, N=40):
    """
    Extracts the 1D power spectrum features from a face image using 
    standardized forensic signal processing.
    """
    # 1. Read the image in grayscale
    img = cv2.imread(image_path, 0)
    if img is None:
        raise ValueError(f"Could not read image at {image_path}")

    # 2. Improved Cropping: Focus on the central 50% to ensure face capture
    h, w = img.shape
    min_dim = min(h, w)
    crop_size = int(min_dim * 0.6) # Take 60% of the smaller dimension
    
    start_y = (h - crop_size) // 2
    start_x = (w - crop_size) // 2
    img = img[start_y:start_y+crop_size, start_x:start_x+crop_size]

    # 3. Apply a Hanning Window to prevent spectral leakage from crop edges
    # This is critical for forensic accuracy.
    window = np.hanning(crop_size).reshape(-1, 1) * np.hanning(crop_size).reshape(1, -1)
    img = img.astype(float) * window

    # 4. 2D Fast Fourier Transform
    f = np.fft.fft2(img)
    fshift = np.fft.fftshift(f)

    # 5. Magnitude and Power Spectrum
    # We use Magnitude Squared (Power) for Azimuthal Averaging
    magnitude = np.abs(fshift)
    power = magnitude**2
    
    # 6. Azimuthally averaged 1D power spectrum
    psd1D = radialProfile.azimuthalAverage(power)

    # 7. Interpolation to fixed size N
    points = np.linspace(0, 1, num=psd1D.size)
    xi = np.linspace(0, 1, num=N)
    interpolated = griddata(points, psd1D, xi, method='linear')
    
    # 8. Correct Normalization (Decibel Scale)
    # We normalize by the DC component (interpolated[0])
    # and then convert to log scale: 10 * log10(P/P_dc)
    epsilon = 1e-12
    normalized_psd = 10 * np.log10((interpolated / (interpolated[0] + epsilon)) + epsilon)
    
    # Shift so that DC is 1.0 (for ZKP scaling simplicity)
    # Most forensic values will then fall between 0.0 and 1.0
    final_features = (normalized_psd + 100) / 100
    final_features = np.clip(final_features, 0, 1)

    return final_features

def main():
    parser = argparse.ArgumentParser(description="Extract face features from images.")
    parser.add_argument("--image", type=str, help="Path to a single image.")
    parser.add_argument("--dir", type=str, default="input_images", help="Directory containing images.")
    args = parser.parse_args()

    if args.image:
        try:
            features = extract_face_features(args.image)
            print(f"Features for {args.image}:")
            print(features)
        except Exception as e:
            print(f"Error processing {args.image}: {e}")
    else:
        image_extensions = ('.png', '.jpg', '.jpeg', '.bmp', '.PNG')
        if not os.path.exists(args.dir):
            print(f"Directory {args.dir} not found.")
            return
            
        files = [f for f in os.listdir(args.dir) if f.endswith(image_extensions)]
        
        if not files:
            print(f"No images found in {args.dir}.")
            return

        for file in files:
            file_path = os.path.join(args.dir, file)
            try:
                features = extract_face_features(file_path)
                print(f"Successfully extracted features from {file}")
            except Exception as e:
                print(f"Error processing {file}: {e}")

if __name__ == "__main__":
    main()
