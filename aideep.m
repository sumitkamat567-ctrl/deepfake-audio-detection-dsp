clc;
clear;
close all;

Fs = 16000;

disp('🎤 Real-Time Deepfake Detection Started...');
disp('Press CTRL + C to stop');

bpFilt = designfilt('bandpassiir', ...
    'FilterOrder',6, ...
    'HalfPowerFrequency1',300, ...
    'HalfPowerFrequency2',3400, ...
    'SampleRate',Fs);

while true

    recObj = audiorecorder(Fs,16,1);
    recordblocking(recObj, 3);
    x = getaudiodata(recObj);

    if isempty(x) || max(abs(x)) == 0
        continue;
    end

    x = x / (max(abs(x)) + eps);

    x = filtfilt(bpFilt, x);

    if mean(abs(x)) < 0.02
        result = '⚪ NO SPEECH';
        color = 'k';

        figure(1); clf;
        text(0.3,0.5,'NO SPEECH','FontSize',25);
        axis off;
        drawnow;
        continue;
    end

    N = length(x);
    w = hamming(N);
    x = x .* w;

    X = fft(x);
    X_mag = abs(X(1:floor(N/2)));
    f = (0:floor(N/2)-1)*(Fs/N);

    if max(X_mag) > 0
        X_mag = X_mag / max(X_mag);
    end

    spectral_centroid = sum(f'.*X_mag) / (sum(X_mag) + eps);
    zcr = sum(abs(diff(sign(x))))/(2*length(x));

    spectral_flatness = exp(mean(log(X_mag + eps))) / (mean(X_mag + eps));

    if (spectral_centroid > 2500) || (zcr > 0.18) || (spectral_flatness > 0.5)
        result = '🔴 DEEPFAKE AUDIO';
        color = 'r';
    else
        result = '🟢 REAL AUDIO';
        color = 'g';
    end

    clc;
    fprintf('===== LIVE DETECTION =====\n\n');
    fprintf('%s\n\n', result);

    fprintf('Centroid : %.2f Hz\n', spectral_centroid);
    fprintf('ZCR      : %.4f\n', zcr);
    fprintf('Flatness : %.4f\n', spectral_flatness);

    figure(1); clf;

    subplot(2,1,1);
    t = (0:length(x)-1)/Fs;
    plot(t, x);
    title('Time Domain Signal');

    subplot(2,1,2);
    plot(f, X_mag);
    xlim([0 2000]);
    title('Frequency Spectrum');

    sgtitle(result, 'Color', color, 'FontSize', 18);

    drawnow;

end