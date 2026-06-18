%% CFO.m
% Central Force Optimization (CFO) ile Sharpe oranýný maksimize etme
% NOT: Short-selling (negatif aðýrlýk) yok => negatifleri 0'a, sonra sum=1'e normalize et.
% Excel okuma/yazma, diðer örneklerde olduðu gibi.

clc; clear; close all;

%% 1) Verileri Oku
specifiedSheetName = '1V24';
filename = 'Data/MatlabData/1v24/1v24DataEmerging.xlsx';
data = xlsread(filename, 1, 'A:W');  % n x d matris (n gözlem, d varlýk)

%% 2) CFO Parametreleri
popSize = 23;       % "Probe" sayýsý (CFO'da bazen "probe" olarak geçer)
maxIter = 1000;      % Maksimum iterasyon

% CFO'ya özgü bazý parametreler:
alpha = 0.1;        % Hýz güncellemesi için sabit (Acceleration gain)
beta  = 0.9;        % "Momentum" veya "gecikme" faktörü (isteðe göre)
epsilon = 1e-12;    % Sýfýra bölmeyi engellemek için küçük sabit

%% 3) CFO'yu Çalýþtýr
[fOPT, xOPT, bestHistory] = cfoAlgorithmSharpe(data, popSize, maxIter, alpha, beta, epsilon);

%% 4) Sonuçlarý Yazdýr
disp('Final Amaç Fonksiyonu Deðeri (Sharpe Oraný - Maksimize Edilen):');
disp(-fOPT);  % Negatif minimize edildiði için tekrar -1 ile çeviriyoruz
disp('Final En Ýyi Aðýrlýklar (xOPT):');
disp(xOPT);

%% 5) Ýyileþme Grafiði
figure;
plot(-bestHistory, 'LineWidth', 1.5);
xlabel('Iterasyon');
ylabel('Sharpe Oraný');
title('CFO Ýyileþme Grafiði (Sharpe Oraný)');
set(gcf,'color','white');

%% 6) Excel'e Kaydetme (xOPT ve kovaryans matrisi)
newExcelPath = 'Data/OutputData/SON/DataDevelopedOutput_CFO.xlsx';

% Dosya yoksa oluþtur
if ~isfile(newExcelPath)
    writematrix([], newExcelPath);  
end

startRow = 1;
writematrix("xOPT", newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['A' num2str(startRow)]);
writematrix(xOPT, newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['B' num2str(startRow)]);

covCFO = evalin('base','covMatrixCFO');  % base workspace'ten çek
startRow = startRow + size(xOPT,1) + 2;
writematrix("covMatrixCFO", newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['A' num2str(startRow)]);
writematrix(covCFO, newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['B' num2str(startRow)]);

disp(['xOPT ve kovaryans matrisi (covMatrixCFO), Excel dosyasýna kaydedildi: ', newExcelPath]);

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%        Aþaðýda yerel (local) cfoAlgorithmSharpe fonksiyonu             %
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

function [fOPT, xOPT, bestHistory] = cfoAlgorithmSharpe(data, popSize, maxIter, alpha, beta, epsilon)
    [n, d] = size(data);
    mu = mean(data);       % Ortalama getiriler
    S  = cov(data);        % Kovaryans matrisi
    rf = 0.00;             % Risksiz faiz oraný (örnekte 0)
    assignin('base','covMatrixCFO', S);  % Excel'e kaydetmek için workspace'e aktar

    % Amaç fonksiyonu = - Sharpe Oraný
    objfun = @(w) -((w * mu' - rf) / sqrt(w * S * w'));

    %% 1) Baþlangýç "Probe" (ajan) konum ve hýzlarý
    X = zeros(popSize, d);   % Konum
    V = zeros(popSize, d);   % Hýz
    fitness = zeros(popSize, 1);

    for i = 1:popSize
        xi = rand(1,d);
        xi = xi / sum(xi);  % normalize
        X(i,:) = xi;
        V(i,:) = 0;         % hýz=0 ile baþlat
        fitness(i) = objfun(xi);
    end

    % En iyi çözümü bul
    [bestVal, bestIdx] = min(fitness);
    bestPos = X(bestIdx,:);
    bestHistory = zeros(maxIter,1);
    bestHistory(1) = bestVal;

    %% 2) CFO Ana Döngüsü
    for iter = 2:maxIter

        % 2a) "Center of mass" veya "Center of mass point" hesaplama
        % CFO literatüründe "U" deniyor. Ýyi fitness -> daha büyük "mass" gibi davranabilir.
        % Minimization -> (best - fit(i)) / (best - worst) vb. yaklaþýmlar var. 
        % Burada basit lineer kütle (M_i) tanýmlayabiliriz:

        [sortedFit, sortIdx] = sort(fitness,'ascend');
        worstVal = sortedFit(end);
        bestValIter = sortedFit(1);

        M = zeros(popSize,1);
        for i = 1:popSize
            % CFO literatürde "mass" genelde 1 / fit(i) gibi veya
            % (worst - fit(i)) gibi tanýmlanýr. Biz bir varyant kullanalým:
            if worstVal == bestValIter
                M(i) = 1;  % fallback (hepsi eþit)
            else
                M(i) = (worstVal - fitness(i)) / (worstVal - bestValIter + epsilon);
            end
        end
        M = M / (sum(M) + epsilon);  % normalizasyon

        % "Center" = sum(M_i * X_i)
        centerOfMass = zeros(1,d);
        for i = 1:popSize
            centerOfMass = centerOfMass + M(i)*X(i,:);
        end

        % 2b) Hýz (V) güncelle
        % CFO tipik form: A_i(t+1) = alpha * (C - X_i(t)), V_i(t+1) = beta * V_i(t) + A_i(t+1)
        % Biz "C" = centerOfMass
        for i = 1:popSize
            Ai = alpha * (centerOfMass - X(i,:));
            V(i,:) = beta*V(i,:) + Ai;

            % 2c) Konum güncelle: X_i(t+1) = X_i(t) + V_i(t+1)
            newX = X(i,:) + V(i,:);

            % Short-selling yok -> negatifleri 0, normalize
            newX(newX<0) = 0;
            s = sum(newX);
            if s == 0
                newX = rand(1,d);
            end
            newX = newX / sum(newX);

            X(i,:) = newX;
        end

        % 2d) Fitness güncelle
        for i = 1:popSize
            fitness(i) = objfun(X(i,:));
        end

        % 2e) En iyi çözüm güncelle
        [currBestVal, currBestIdx] = min(fitness);
        if currBestVal < bestVal
            bestVal = currBestVal;
            bestPos = X(currBestIdx,:);
        end

        bestHistory(iter) = bestVal;
    end

    fOPT = bestVal;   % Negatif Sharpe
    xOPT = bestPos;   % En iyi aðýrlýklar
end
