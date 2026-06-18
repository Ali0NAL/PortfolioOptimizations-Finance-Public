%% PSO.m
% Particle Swarm Optimization (PSO) ile Sharpe Oraný Maksimize Etme
% NOT: Short-selling (negatif aðýrlýk) yok => negatifleri 0'a, ardýndan sum=1'e normalize et.
% Excel okuma ve yazma iþlemleri, diðer örneklerdekiyle ayný mantýktadýr.

clc; clear; close all;

%% 1) Verileri Oku
specifiedSheetName = '1V24';
filename = 'Data/MatlabData/1v24/1v24DataEmerging.xlsx';
data = xlsread(filename, 1, 'A:W');  % n x d matris (n gözlem, d varlýk)

%% 2) PSO Parametreleri
popSize = 23;       % Parçacýk sayýsý
maxIter = 1000;      % Maksimum iterasyon
w       = 0.7;      % Atalet (inertia) çarpaný
c1      = 1.5;      % Bireysel (cognitive) öðrenme katsayýsý
c2      = 1.5;      % Sosyal (group) öðrenme katsayýsý

%% 3) PSO'yu Çalýþtýr
[fOPT, xOPT, bestHistory] = psoAlgorithmSharpe(data, popSize, maxIter, w, c1, c2);

%% 4) Sonuçlarý Yazdýr
disp('Final Amaç Fonksiyonu Deðeri (Sharpe Oraný - Maksimize Edilen):');
disp(-fOPT);  % Negatif Sharpe minimize edildi, geri çevirerek gösteriyoruz
disp('Final En Ýyi Aðýrlýklar (xOPT):');
disp(xOPT);

%% 5) Ýyileþme Grafiði
figure;
plot(-bestHistory, 'LineWidth', 1.5);
xlabel('Iterasyon');
ylabel('Sharpe Oraný');
title('PSO Ýyileþme Grafiði (Sharpe Oraný)');
set(gcf,'color','white');

%% 6) Excel'e Kaydetme (xOPT ve kovaryans matrisi)
newExcelPath = 'Data/OutputData/DataEmergingOutput_PSO.xlsx';

% Dosya yoksa oluþtur
if ~isfile(newExcelPath)
    writematrix([], newExcelPath);  
end

% xOPT'yi kaydet
startRow = 1;
writematrix("xOPT", newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['A' num2str(startRow)]);
writematrix(xOPT, newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['B' num2str(startRow)]);

% Kovaryans matrisini kaydet (covMatrixPSO)
covPSO = evalin('base','covMatrixPSO');  % base workspace'ten çek
startRow = startRow + size(xOPT,1) + 2;
writematrix("covMatrixPSO", newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['A' num2str(startRow)]);
writematrix(covPSO, newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['B' num2str(startRow)]);

disp(['xOPT ve kovaryans matrisi (covMatrixPSO), Excel dosyasýna kaydedildi: ', newExcelPath]);

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%        Aþaðýda yerel (local) psoAlgorithmSharpe fonksiyonu             %
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
function [fOPT, xOPT, bestHistory] = psoAlgorithmSharpe(data, popSize, maxIter, w, c1, c2)

    [n, d] = size(data);
    mu = mean(data);     % Ortalama getiriler
    S  = cov(data);      % Kovaryans matrisi
    rf = 0.00;           % Risksiz faiz oraný
    assignin('base','covMatrixPSO', S);  % Excel'e kaydetmek için workspace'e at

    % Amaç Fonksiyonu (Negatif Sharpe Oraný)
    objfun = @(w) -((w * mu' - rf) / sqrt(w * S * w'));

    %% 1) Parçacýklarýn Baþlangýç Konum ve Hýzlarýný Oluþtur
    X = zeros(popSize, d);       % Konumlar
    V = zeros(popSize, d);       % Hýzlar
    pBest = zeros(popSize, d);   % Her parçacýðýn en iyi konumu
    pBestVal = inf(popSize,1);   % Her parçacýðýn en iyi fitness deðeri

    for i = 1:popSize
        xi = rand(1,d);
        xi = xi / sum(xi);   % normalize
        X(i,:) = xi;
        V(i,:) = 0;         % Hýz 0 veya küçük rastgele olabilir

        % Baþlangýç fitness
        fVal = objfun(X(i,:));
        pBestVal(i) = fVal;
        pBest(i,:)  = X(i,:);
    end

    % Popülasyon içinden global en iyi deðer
    [gBestVal, gBestIdx] = min(pBestVal);
    gBest = pBest(gBestIdx,:);

    bestHistory = zeros(maxIter,1);
    bestHistory(1) = gBestVal;

    %% 2) PSO Ana Döngüsü
    for iter = 2:maxIter

        for i = 1:popSize
            % Klasik PSO hýz güncelleme
            r1 = rand(1,d);
            r2 = rand(1,d);

            V(i,:) = w * V(i,:) ...
                   + c1 * r1 .* (pBest(i,:) - X(i,:)) ...
                   + c2 * r2 .* (gBest       - X(i,:));

            % Konum güncelleme
            newX = X(i,:) + V(i,:);

            % Short-selling yok => negatifleri 0 yap, normalize
            newX(newX < 0) = 0;
            s = sum(newX);
            if s == 0
                newX = rand(1,d);
            end
            newX = newX / sum(newX);

            % Deðiþiklikleri kaydet
            X(i,:) = newX;
        end

        % Her parçacýk için fitness güncelle
        for i = 1:popSize
            fVal = objfun(X(i,:));

            % Parçacýk en iyisi kontrolü (pBest)
            if fVal < pBestVal(i)
                pBestVal(i) = fVal;
                pBest(i,:)  = X(i,:);
            end

            % Global en iyisi kontrolü
            if fVal < gBestVal
                gBestVal = fVal;
                gBest = X(i,:);
            end
        end

        bestHistory(iter) = gBestVal;
    end

    % 3) Sonuç
    fOPT = gBestVal;    % Negatif Sharpe
    xOPT = gBest;       % En iyi aðýrlýklar
end
