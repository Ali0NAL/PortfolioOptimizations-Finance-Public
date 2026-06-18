%% GbSA.m
% Gravity-based Search Algorithm (GbSA) ile Sharpe Oranýný Maksimize Etme
% NOT: Short-selling (negatif aðýrlýk) yok => negatifleri 0'a, ardýndan sum=1'e normalize et.
% Excel okuma ve yazma iþlemleri, önceki örneklerle benzer mantýkta tutulmuþtur.

clc; clear; close all;

%% 1) Verileri Oku
specifiedSheetName = '1V24';
filename = 'Data/MatlabData/1v24/1v24DataEmerging.xlsx';
data = xlsread(filename, 1, 'A:W');  % n x d matris (n gözlem, d varlýk)

%% 2) GbSA Parametreleri
popSize    = 23;    % Ajan (birey) sayýsý
maxIter    = 1000;   % Maksimum iterasyon
G0         = 50;    % Baþlangýç yerçekimi sabiti
alpha      = 20;    % Azalma hýzý (G(t) = G0 * exp(-alpha * t/maxIter))
epsilon    = 1e-12; % Küçük sabit (0'a bölmeyi önlemek için)

%% 3) GbSA Algoritmasýný Çalýþtýr
[fOPT, xOPT, bestHistory] = gbsaAlgorithmSharpe(data, popSize, maxIter, G0, alpha, epsilon);

%% 4) Sonuçlarý Yazdýr
disp('Final Amaç Fonksiyonu Deðeri (Sharpe Oraný - Maksimize Edilen):');
disp(-fOPT);  % Negatif minimize ettiðimiz için asýl Sharpe = -fOPT
disp('Final En Ýyi Aðýrlýklar (xOPT):');
disp(xOPT);

%% 5) Ýyileþme Grafiði
figure;
plot(-bestHistory, 'LineWidth', 1.5);
xlabel('Iterasyon');
ylabel('Sharpe Oraný');
title('Gravity-based Search Algorithm (GbSA) Ýyileþme Grafiði (Sharpe Oraný)');
set(gcf,'color','white');

%% 6) Excel'e Kaydetme (xOPT ve kovaryans matrisi)
newExcelPath = 'Data/OutputData/DataEmergingOutput_GbSA.xlsx';

% Dosya yoksa oluþtur
if ~isfile(newExcelPath)
    writematrix([], newExcelPath);  
end

startRow = 1;
writematrix("xOPT", newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['A' num2str(startRow)]);
writematrix(xOPT, newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['B' num2str(startRow)]);

covGbSA = evalin('base','covMatrixGbSA');  % base workspace'ten çek
startRow = startRow + size(xOPT,1) + 2;
writematrix("covMatrixGbSA", newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['A' num2str(startRow)]);
writematrix(covGbSA, newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['B' num2str(startRow)]);

disp(['xOPT ve kovaryans matrisi (covMatrixGbSA), Excel dosyasýna kaydedildi: ', newExcelPath]);

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%   Aþaðýda yerel (local) gbsaAlgorithmSharpe fonksiyonu tanýmlanmýþtýr.  %
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
function [fOPT, xOPT, bestHistory] = gbsaAlgorithmSharpe(data, popSize, maxIter, G0, alpha, epsilon)
    [n, d] = size(data);
    mu = mean(data);        % Ortalama getiriler
    S  = cov(data);         % Kovaryans matrisi
    rf = 0.00;              % Risksiz faiz (burada 0 varsayýldý)
    assignin('base','covMatrixGbSA', S);  % Excel'e kaydetmek için workspace'e at

    % Amaç Fonksiyonu (Negatif Sharpe Oraný)
    objfun = @(w) -((w * mu' - rf) / sqrt(w * S * w'));

    %% 1) Baþlangýç Popülasyonu
    X = zeros(popSize, d);  % Ajan konumlarý
    V = zeros(popSize, d);  % Ajan hýzlarý
    fitness = zeros(popSize,1);

    for i = 1:popSize
        xi = rand(1,d);
        xi = xi / sum(xi);
        X(i,:) = xi;
        V(i,:) = 0;  % Hýz 0 ile baþlatýlabilir
        fitness(i) = objfun(xi);
    end

    % En iyi çözümü bul
    [bestVal, bestIdx] = min(fitness);
    bestSol = X(bestIdx,:);
    bestHistory = zeros(maxIter,1);
    bestHistory(1) = bestVal;

    %% 2) GbSA Ana Döngüsü
    for iter = 2:maxIter

        % 2a) Gravitasyon sabiti G(t) = G0 * exp(-alpha * (iter/maxIter))
        Gt = G0 * exp(-alpha * (iter/maxIter));

        % 2b) Ajanlarýn kütlesi: M_i ~ 1 / (1 + fitness(i)), daha iyi (küçük) => daha büyük kütle
        M = zeros(popSize,1);
        for i = 1:popSize
            M(i) = 1/(1+fitness(i));
        end
        M = M / (sum(M) + epsilon);  % normalizasyon

        % 2c) Her ajan üzerindeki net kuvveti hesapla
        F = zeros(popSize, d);
        for i = 1:popSize
            for j = 1:popSize
                if j == i, continue; end
                dist = norm(X(i,:) - X(j,:)) + epsilon;  % uzaklýk
                % Kütle çekim formülü benzeri
                F(i,:) = F(i,:) + rand(1,d) .* M(j) * Gt ./ dist .* (X(j,:) - X(i,:));
            end
        end

        % 2d) Hýz ve konum güncellemesi
        for i = 1:popSize
            Ai = F(i,:) / (M(i) + epsilon);  % ivme
            % Hýz:
            V(i,:) = rand(1,d).* V(i,:) + Ai;
            % Konum:
            newX = X(i,:) + V(i,:);
            % short-selling yok => negatifleri 0, normalize
            newX(newX<0) = 0;
            if sum(newX)==0
                newX = rand(1,d);
            end
            newX = newX / sum(newX);

            X(i,:) = newX;
        end

        % 2e) Fitness güncelle
        for i = 1:popSize
            fitness(i) = objfun(X(i,:));
        end

        % 2f) En iyi güncelle
        [currBestVal, currBestIdx] = min(fitness);
        if currBestVal < bestVal
            bestVal = currBestVal;
            bestSol = X(currBestIdx,:);
        end

        bestHistory(iter) = bestVal;
    end

    fOPT = bestVal;
    xOPT = bestSol;  % en iyi portföy
end
