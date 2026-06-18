%% BH.m
% Black Hole (BH) algoritmasý ile Sharpe oranýný maksimize etme
% NOT: Short-selling (negatif aðýrlýk) yok => negatifleri 0'a, sonra sum=1'e normalize et.
% Excel okuma/yazma, önceki örneklerle benzer þekilde hazýrlanmýþtýr.

clc; clear; close all;

%% 1) Verileri Oku
specifiedSheetName = '1V23';
filename = 'Data/MatlabData/1v23/1v23DataDeveloped.xlsx';
data = xlsread(filename, 1, 'A:W');  % n x d matris (n gözlem, d varlýk)

%% 2) BH Parametreleri
popSize = 23;       % Yýldýz (star) sayýsý
maxIter = 1000;      % Maksimum iterasyon

%% 3) BH Algoritmasýný Çalýþtýr
[fOPT, xOPT, bestHistory] = bhAlgorithmSharpe(data, popSize, maxIter);

%% 4) Sonuçlarý Yazdýr
disp('Final Amaç Fonksiyonu Deðeri (Sharpe Oraný - Maksimize Edilen):');
disp(-fOPT);  % Negatif minimize edildiði için tekrar - ile çeviriyoruz
disp('Final En Ýyi Aðýrlýklar (xOPT):');
disp(xOPT);

%% 5) Ýyileþme Grafiði
figure;
plot(-bestHistory, 'LineWidth', 1.5);
xlabel('Iterasyon');
ylabel('Sharpe Oraný');
title('Black Hole (BH) Ýyileþme Grafiði (Sharpe Oraný)');
set(gcf,'color','white');

%% 6) Excel'e Kaydetme (xOPT ve kovaryans matrisi)
newExcelPath = 'Data/OutputData/SON/DataDevelopedOutput_BH.xlsx';

% Dosya yoksa oluþtur
if ~isfile(newExcelPath)
    writematrix([], newExcelPath);  
end

startRow = 1;
writematrix("xOPT", newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['A' num2str(startRow)]);
writematrix(xOPT, newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['B' num2str(startRow)]);

covBH = evalin('base','covMatrixBH');  % base workspace'ten çek
startRow = startRow + size(xOPT,1) + 2;
writematrix("covMatrixBH", newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['A' num2str(startRow)]);
writematrix(covBH, newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['B' num2str(startRow)]);

disp(['xOPT ve kovaryans matrisi (covMatrixBH), Excel dosyasýna kaydedildi: ', newExcelPath]);

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%       Aþaðýda yerel (local) bhAlgorithmSharpe fonksiyonu               %
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
function [fOPT, xOPT, bestHistory] = bhAlgorithmSharpe(data, popSize, maxIter)
    [n, d] = size(data);
    mu = mean(data);           % Ortalama getiriler
    S  = cov(data);            % Kovaryans matrisi
    rf = 0.00;                 % Risksiz faiz (bu örnekte 0)
    assignin('base','covMatrixBH', S);  % Excel'e kaydetmek için workspace'e at

    % Amaç Fonksiyonu = Negatif Sharpe Oraný
    objfun = @(w) -((w * mu' - rf) / sqrt(w * S * w'));

    %% 1) Baþlangýç Popülasyonu (Stars) Oluþturma
    X = zeros(popSize, d);   % Yýldýzlarýn konumlarý
    fitness = zeros(popSize, 1);

    for i = 1:popSize
        xi = rand(1,d);
        xi = xi / sum(xi);   % normalize (short-selling yok)
        X(i,:) = xi;
        fitness(i) = objfun(xi);
    end

    % En iyi (min fitness) yýldýz => black hole
    [bestVal, bestIdx] = min(fitness);
    blackHole = X(bestIdx,:);

    bestHistory = zeros(maxIter,1);
    bestHistory(1) = bestVal;

    %% 2) BH Ana Döngüsü
    for iter = 2:maxIter

        % 2a) Black Hole güncel konum ve fitness
        [bestVal, bestIdx] = min(fitness);
        blackHole = X(bestIdx,:);

        % 2b) Olay ufku (event horizon) hesabý
        % Genelde: R = fBH / sum(f)   (fBH = en iyi fitness; sum(f) = pop total fitness)
        % Burada "negatif Sharpe" => en iyi = min => fBH <= f(i)
        % R = bestVal / (sum(fitness) + eps)
        fSum = sum(fitness) + 1e-12;
        eventHorizon = bestVal / fSum;

        % 2c) Yýldýzlarý black hole'a doðru çek
        % Basit yaklaþým: her star X(i) => X(i) + rand*(blackHole - X(i))
        for i = 1:popSize
            if i == bestIdx, continue; end  % black hole kendini güncellemez
            newX = X(i,:) + rand(1,d).*(blackHole - X(i,:));

            % Short-selling kýsýtý => negatifleri 0, normalize
            newX(newX < 0) = 0;
            s = sum(newX);
            if s == 0
                newX = rand(1,d);
            end
            newX = newX / sum(newX);

            X(i,:) = newX;
        end

        % 2d) Her star'ýn event horizon içinde kalýp kalmadýðýný kontrol
        for i = 1:popSize
            if i == bestIdx, continue; end
            dist = norm(X(i,:) - blackHole);
            if dist < eventHorizon
                % Bu star event horizon tarafýndan "yutuldu"
                % => rastgele baþka bir konuma yerleþtir
                rX = rand(1,d);
                rX = rX / sum(rX);
                X(i,:) = rX;
            end
        end

        % 2e) Fitness'larý güncelle
        for i = 1:popSize
            fitness(i) = objfun(X(i,:));
        end

        % 2f) En iyiye dair kayýt
        [currBestVal, currBestIdx] = min(fitness);
        if currBestVal < bestVal
            bestVal = currBestVal;
        end

        bestHistory(iter) = bestVal;
    end

    % 3) En iyi çözüm ve deðer
    fOPT = bestVal;                 % negatif Sharpe
    xOPT = X(currBestIdx,:);        % black hole'un güncel konumu
end
