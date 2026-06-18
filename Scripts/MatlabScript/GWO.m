%% GWO.m
% Grey Wolf Optimizer (GWO) ile Sharpe oranýný maksimize etme
% NOT: Short-selling (negatif aðýrlýk) istemiyoruz -> negatifleri 0'la, toplam=1'e normalize et.
% Excel okuma ve yazma iþlemleri, önceki örneklerdekiyle ayný mantýkta tutulmuþtur.

clc; clear; close all;

%% 1) Verileri Oku
specifiedSheetName = '1V24';
filename = 'Data/MatlabData/1v24/1v24DataEmerging.xlsx';
data = xlsread(filename, 1, 'A:W');  % n x d matris (n gözlem, d varlýk)

%% 2) GWO Parametreleri
popSize = 23;       % Sürüdeki kurt (wolf) sayýsý
maxIter = 1000;      % Maksimum iterasyon

%% 3) GWO'yu Çalýþtýr
[fOPT, xOPT, bestHistory] = gwoAlgorithmSharpe(data, popSize, maxIter);

%% 4) Sonuçlarý Yazdýr
disp('Final Amaç Fonksiyonu Deðeri (Sharpe Oraný - Maksimize Edilen):');
disp(-fOPT);  % Negatif minimize edildiði için ters çeviriyoruz
disp('Final En Ýyi Aðýrlýklar (xOPT):');
disp(xOPT);

%% 5) Ýyileþme Grafiði
figure;
plot(-bestHistory, 'LineWidth', 1.5);
xlabel('Iterasyon');
ylabel('Sharpe Oraný');
title('Grey Wolf Optimizer Ýyileþme Grafiði (Sharpe Oraný)');
set(gcf,'color','white');

%% 6) Excel'e Kaydetme (xOPT ve kovaryans matrisi)
newExcelPath = 'Data/OutputData/DataEmergingOutput_GWO.xlsx';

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

% Kovaryans matrisini kaydet (covMatrixGWO)
covGWO = evalin('base','covMatrixGWO');  % base workspace'ten çek
startRow = startRow + size(xOPT,1) + 2;
writematrix("covMatrixGWO", newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['A' num2str(startRow)]);
writematrix(covGWO, newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['B' num2str(startRow)]);

disp(['xOPT ve kovaryans matrisi (covMatrixGWO), Excel dosyasýna kaydedildi: ', newExcelPath]);

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%        Aþaðýda yerel (local) gwoAlgorithmSharpe fonksiyonu             %
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
function [fOPT, xOPT, bestHistory] = gwoAlgorithmSharpe(data, popSize, maxIter)

    [n, d] = size(data);
    mu = mean(data);     % ortalama getiriler
    S  = cov(data);      % kovaryans matrisi
    rf = 0.00;           % risksiz faiz oraný (örnek olarak 0)
    assignin('base','covMatrixGWO', S);  % Excel'e kaydetmek için workspace'e at

    % Amaç Fonksiyonu (Negatif Sharpe Oraný)
    objfun = @(w) -((w * mu' - rf) / sqrt(w * S * w'));

    %% 1) Baþlangýç Sürüsü (population) oluþturma
    % Her kurtun pozisyonu: 1 x d, [0,1] aralýðýnda rastgele, sum=1 normalize
    X = zeros(popSize, d);
    fitness = zeros(popSize,1);
    for i = 1:popSize
        xRand = rand(1,d);
        xRand = xRand / sum(xRand);
        X(i,:) = xRand;
        fitness(i) = objfun(X(i,:));
    end

    % En iyi üç kurt: Alpha, Beta, Delta
    % (Alpha = en iyi, Beta = 2. en iyi, Delta = 3. en iyi)
    [sortedFit, sortIdx] = sort(fitness, 'ascend'); 
    alphaPos = X(sortIdx(1),:); alphaFit = sortedFit(1);
    betaPos  = X(sortIdx(2),:); betaFit  = sortedFit(2);
    deltaPos = X(sortIdx(3),:); deltaFit = sortedFit(3);

    bestHistory = zeros(maxIter,1);
    bestHistory(1) = alphaFit;

    %% 2) GWO Ana Döngüsü
    for iter = 2:maxIter

        % a parametresi, 2'den 0'a doðru azalýr
        a = 2 - 2*(iter/maxIter);

        for i = 1:popSize
            % Her kurt (wolf) pozisyonunu alpha, beta, delta'ya göre güncelle
            Xi = X(i,:);

            % --- 1) Alpha'ya göre ---
            A1 = 2*a*rand(1,d) - a;
            C1 = 2*rand(1,d);
            D_alpha = abs(C1 .* alphaPos - Xi);
            X1 = alphaPos - A1 .* D_alpha;

            % --- 2) Beta'ya göre ---
            A2 = 2*a*rand(1,d) - a;
            C2 = 2*rand(1,d);
            D_beta = abs(C2 .* betaPos - Xi);
            X2 = betaPos - A2 .* D_beta;

            % --- 3) Delta'ya göre ---
            A3 = 2*a*rand(1,d) - a;
            C3 = 2*rand(1,d);
            D_delta = abs(C3 .* deltaPos - Xi);
            X3 = deltaPos - A3 .* D_delta;

            % Kurtun yeni konumu = (X1 + X2 + X3)/3
            newX = (X1 + X2 + X3) / 3;

            % Short-selling kýsýtý -> negatifleri 0'a çek, normalize
            newX(newX < 0) = 0;
            s = sum(newX);
            if s == 0
                newX = rand(1,d);
            end
            newX = newX / sum(newX);

            % Atama
            X(i,:) = newX;
        end

        % Tüm kurtlarýn fitness'ýný güncelle
        for i = 1:popSize
            fitness(i) = objfun(X(i,:));
        end

        % Alpha, Beta, Delta güncelle
        [sortedFit, sortIdx] = sort(fitness, 'ascend'); 
        alphaPos = X(sortIdx(1),:); alphaFit = sortedFit(1);
        betaPos  = X(sortIdx(2),:); betaFit  = sortedFit(2);
        deltaPos = X(sortIdx(3),:); deltaFit = sortedFit(3);

        bestHistory(iter) = alphaFit;
    end

    % 3) En iyi kurt (alpha) çözüm
    fOPT = alphaFit;  
    xOPT = alphaPos;  
end
