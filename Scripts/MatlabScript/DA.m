%% DA.m
% Dragonfly Algorithm (DA) ile Sharpe oranýný maksimize etmek
% NOT: Short-selling (negatif aðýrlýk) istemiyoruz -> negatifleri 0'la, toplam=1'e normalize et.
% Excel okuma ve yazma iþlemleri, önceki örneklerle benzer þekilde tutulmuþtur.

clc; clear; close all;

%% 1) Verileri Oku
specifiedSheetName = '1V24';
filename = 'Data/MatlabData/1v24/1v24DataEmerging.xlsx';
data = xlsread(filename, 1, 'A:W');  % n x d matris (n gözlem, d varlýk)

%% 2) DA Parametreleri
popSize = 23;       % Sürüdeki (dragonfly) sayýsý
maxIter = 1000;      % Maksimum iterasyon
wMax = 0.9;         % Maks. atalet (inertia) aðýrlýðý
wMin = 0.4;         % Min. atalet (inertia) aðýrlýðý
cSeparation = 0.5;  % Ayrýþma (Separation) katsayýsý
cAlignment  = 0.5;  % Uyum (Alignment) katsayýsý
cCohesion   = 0.5;  % Birleþme (Cohesion) katsayýsý
cFood       = 2.0;  % En iyi konuma çekilme katsayýsý
cEnemy      = 2.0;  % En kötü konumdan uzaklaþma katsayýsý

%% 3) DA'yý Çalýþtýr
[fOPT, xOPT, bestHistory] = daAlgorithmSharpe( ...
    data, popSize, maxIter, wMax, wMin, ...
    cSeparation, cAlignment, cCohesion, cFood, cEnemy);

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
title('Dragonfly Algorithm Ýyileþme Grafiði (Sharpe Oraný)');
set(gcf,'color','white');

%% 6) Excel'e Kaydetme (xOPT ve kovaryans matrisi)
newExcelPath = 'Data/OutputData/SON/DataDevelopedOutput_DA.xlsx';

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

% Kovaryans matrisini kaydet (covMatrixDA)
covDA = evalin('base','covMatrixDA');  % base workspace'ten çek
startRow = startRow + size(xOPT,1) + 2;
writematrix("covMatrixDA", newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['A' num2str(startRow)]);
writematrix(covDA, newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['B' num2str(startRow)]);

disp(['xOPT ve kovaryans matrisi (covMatrixDA), Excel dosyasýna kaydedildi: ', newExcelPath]);

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%        Aþaðýda yerel (local) daAlgorithmSharpe fonksiyonu              %
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
function [fOPT, xOPT, bestHistory] = daAlgorithmSharpe( ...
    data, popSize, maxIter, wMax, wMin, ...
    cSeparation, cAlignment, cCohesion, cFood, cEnemy)

    [n, d] = size(data);
    mu = mean(data);    % ortalama getiriler
    S  = cov(data);     % kovaryans matrisi
    rf = 0.00;          % risksiz faiz (örnek olarak 0 alýnmýþtýr)
    assignin('base','covMatrixDA', S);  % Excel'e kaydedebilmek için workspace'e aktar

    % Amaç Fonksiyonu (Negatif Sharpe Oraný)
    objfun = @(w) -((w * mu' - rf) / sqrt(w * S * w'));

    %% 1) Baþlangýç Sürü (dragonflies) konumlarý ve hýzlarý
    % Her birey (konum): [1 x d], [0,1] aralýðýna clamp ve normalize
    X = zeros(popSize, d);
    for i = 1:popSize
        xrand = rand(1,d);
        xrand = xrand / sum(xrand);
        X(i,:) = xrand;
    end
    % Hýz (Velocity) -> 0 ile baþlat
    V = zeros(popSize, d);

    % Her bireyin fitness deðeri
    fitness = zeros(popSize,1);
    for i = 1:popSize
        fitness(i) = objfun(X(i,:));
    end

    % En iyi (Food) ve en kötü (Enemy) konumu tespit et
    [bestVal, bestIdx]  = min(fitness);
    [worstVal, worstIdx] = max(fitness);
    FoodPos  = X(bestIdx,:);   % "Food" => en iyi (düþük fitness)
    FoodFit  = bestVal;
    EnemyPos = X(worstIdx,:);  % "Enemy" => en kötü
    % (Not: fits = min -> best, max -> worst)

    % Kayýt
    bestHistory = zeros(maxIter,1);
    bestHistory(1) = bestVal;

    %% 2) DA Ana Döngüsü
    for iter = 2:maxIter

        % Atalet aðýrlýðýný iterasyona göre azalt
        w = wMax - ((wMax - wMin) * (iter / maxIter));

        % Her bir dragonfly (iç döngü)
        for i = 1:popSize

            % 2a) Separation, Alignment, Cohesion bileþenlerini hesaplamak için
            % yakýn komþularý bul
            Xi = X(i,:);
            neighbors = [];  % komþularýn indeks listesi

            % Basit yaklaþým: Komþuluk yarýçapý = adaptif olarak swarm boyutuna göre
            % ya da sabit bir radius. Örneðin:
            radius = 0.2;  % parametreye göre ayarlanabilir
            for j = 1:popSize
                if j == i, continue; end
                dist = norm(X(j,:) - Xi);
                if dist < radius
                    neighbors(end+1) = j; %#ok<AGROW>
                end
            end

            if ~isempty(neighbors)
                % Separation
                Si = zeros(1,d);
                % Alignment
                Ai = zeros(1,d);
                % Cohesion
                Ci = zeros(1,d);

                for nb = neighbors
                    distVec = Xi - X(nb,:);
                    Si = Si + (distVec / (norm(distVec)+1e-9));
                    Ai = Ai + V(nb,:);
                    Ci = Ci + X(nb,:);
                end
                Si = -Si / numel(neighbors);  % Separation = ortalama ters yön
                Ai = Ai / numel(neighbors);
                Ci = (Ci / numel(neighbors)) - Xi;
            else
                Si = zeros(1,d);
                Ai = zeros(1,d);
                Ci = zeros(1,d);
            end

            % 2b) Gýda (Food) ve Düþman (Enemy) yönelimleri
            distToFood  = FoodPos - Xi;
            distToEnemy = EnemyPos - Xi;

            % 2c) Yeni hýz = w*V + cSeparation*Si + cAlignment*Ai + cCohesion*Ci
            %                 + cFood*(distToFood) - cEnemy*(distToEnemy)
            newV = w*V(i,:) ...
                 + cSeparation*Si ...
                 + cAlignment*Ai ...
                 + cCohesion*Ci ...
                 + cFood*(distToFood) ...
                 - cEnemy*(distToEnemy);

            % 2d) Yeni konum = Xi + newV
            newX = Xi + newV;

            % Short-selling kýsýtý -> negatifleri 0 yap, normalize
            newX(newX < 0) = 0;
            s = sum(newX);
            if s == 0
                newX = rand(1,d);
            end
            newX = newX / sum(newX);

            % Pozisyon ve hýz vektörlerini güncelle
            X(i,:) = newX;
            V(i,:) = newV;
        end

        % 2e) Her bireyin fitness'ýný güncelle
        for i = 1:popSize
            fitness(i) = objfun(X(i,:));
        end

        % 2f) Food ve Enemy güncelle
        [currBestVal, currBestIdx] = min(fitness);
        if currBestVal < FoodFit
            FoodFit = currBestVal;
            FoodPos = X(currBestIdx,:);
        end
        [currWorstVal, currWorstIdx] = max(fitness);
        EnemyPos = X(currWorstIdx,:); 
        % (Enemy fit deðeri istenirse currWorstVal alýnýr)

        % 2g) global en iyiyi kaydet
        bestVal = FoodFit;
        bestHistory(iter) = bestVal;
    end

    % 3) En iyi çözüm ve deðer
    fOPT = bestVal;  % negatif Sharpe
    xOPT = FoodPos;  % en iyi konum (dragonfly)
end
