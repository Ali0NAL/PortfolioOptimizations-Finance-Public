%% GSA.m
% Gravitational Search Algorithm (GSA) ile Sharpe Oranýný Maksimize Etme
% NOT: Short-selling (negatif aðýrlýk) istemiyoruz -> negatifleri 0'la, toplam=1'e normalize et.
% Excel okuma ve yazma iþlemleri, diðer örneklerdekine benzer þekilde tutulmuþtur.

clc; clear; close all;

%% 1) Verileri Oku
specifiedSheetName = '1V24';
filename = 'Data/MatlabData/1v24/1v24DataEmerging.xlsx';
data = xlsread(filename, 1, 'A:W');  % n x d matris

%% 2) GSA Parametreleri
popSize = 23;      % Ajan (mass) sayýsý
maxIter = 1000;     % Maksimum iterasyon
G0      = 100;     % Baþlangýç gravitasyonel sabiti (G)
alpha   = 20;      % G güncellerken kullanýlan hýz (ör. G(t) = G0 * exp(-alpha * t / maxIter)
epsilon = 1e-12;   % Küçük sabit (bölme sýfýra yaklaþmasýn diye)

%% 3) GSA'yý Çalýþtýr
[fOPT, xOPT, bestHistory] = gsaAlgorithmSharpe(data, popSize, maxIter, G0, alpha, epsilon);

%% 4) Sonuçlarý Yazdýr
disp('Final Amaç Fonksiyonu Deðeri (Sharpe Oraný - Maksimize Edilen):');
disp(-fOPT);  % Negatif minimize edildi, tekrar negatifle çeviriyoruz
disp('Final En Ýyi Aðýrlýklar (xOPT):');
disp(xOPT);

%% 5) Ýyileþme Grafiði
figure;
plot(-bestHistory, 'LineWidth', 1.5);
xlabel('Iterasyon');
ylabel('Sharpe Oraný');
title('GSA Ýyileþme Grafiði (Sharpe Oraný)');
set(gcf,'color','white');

%% 6) Excel'e Kaydetme (xOPT ve kovaryans matrisi)
newExcelPath = 'Data/OutputData/DataEmergingOutput_GSA.xlsx';

% Dosya yoksa oluþtur
if ~isfile(newExcelPath)
    writematrix([], newExcelPath);  
end

startRow = 1;
writematrix("xOPT", newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['A' num2str(startRow)]);
writematrix(xOPT, newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['B' num2str(startRow)]);

% Kovaryans matrisini kaydet (covMatrixGSA)
covGSA = evalin('base','covMatrixGSA');  % base workspace'ten çek
startRow = startRow + size(xOPT,1) + 2;
writematrix("covMatrixGSA", newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['A' num2str(startRow)]);
writematrix(covGSA, newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['B' num2str(startRow)]);

disp(['xOPT ve kovaryans matrisi (covMatrixGSA), Excel dosyasýna kaydedildi: ', newExcelPath]);

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%      Aþaðýda yerel (local) gsaAlgorithmSharpe fonksiyonu               %
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
function [fOPT, xOPT, bestHistory] = gsaAlgorithmSharpe(data, popSize, maxIter, G0, alpha, epsilon)

    [n, d] = size(data);
    mu = mean(data);          % ortalama getiriler
    S  = cov(data);           % kovaryans matrisi
    rf = 0.00;                % risksiz faiz (örnek olarak 0)
    assignin('base','covMatrixGSA', S);  % Excel'e kaydetmek için workspace'e at

    % Amaç fonksiyonu: Negatif Sharpe Oraný
    objfun = @(w) -((w * mu' - rf) / sqrt(w * S * w'));

    %% 1) Baþlangýç Popülasyonu (pozisyonlar ve hýzlar)
    X = zeros(popSize, d);  % Ajan konumlarý
    V = zeros(popSize, d);  % Ajan hýzlarý

    fitness = zeros(popSize,1);
    for i = 1:popSize
        xi = rand(1,d);
        xi = xi / sum(xi);   % normalize
        X(i,:) = xi;
        V(i,:) = 0;          % hýz = 0 ile baþlayabilir
        fitness(i) = objfun(xi);
    end

    % En iyi ajanýn kaydý
    [bestVal, bestIdx] = min(fitness);
    bestPos = X(bestIdx,:);
    bestHistory = zeros(maxIter,1);
    bestHistory(1) = bestVal;

    %% 2) GSA Ana Döngüsü
    for iter = 2:maxIter

        % 2a) Fitness'i sýralama ve kütle hesaplama
        %    (iyi fitness'a sahip ajanlar daha büyük kütleye sahip olacak)
        [sortedFit, sortedIdx] = sort(fitness,'ascend'); 
        worstVal = sortedFit(end);
        bestValIter = sortedFit(1);

        % Normalization (lineer) -> "Mi ~ (fit(i) - worst)/(best - worst)"
        M = zeros(popSize,1);
        for i = 1:popSize
            M(i) = (fitness(i) - worstVal) / (bestValIter - worstVal + epsilon);
            % Minimization => Ters mantýk: en iyi (fitness en küçük) => 1'e yakýn
            % Aslýnda GSA makalelerinde "M(i) ~ (best - fit(i)) / (best - worst)"
            % gibi formüller de görebilirsiniz. Aþaðýda, sadece bir versiyon.
            M(i) = 1 - M(i);  % Ters çevirme (iyi = büyük kütle)
        end

        % normalize mass
        M = M / sum(M + epsilon);

        % 2b) Gravitasyon sabiti G(t) güncelle
        %    Örneðin: G(t) = G0 * exp(-alpha*(t/maxIter))
        Gt = G0 * exp(-alpha * (iter/maxIter));

        % 2c) Her ajan için net kuvvet (F) hesapla
        % Net ivme A = F/M
        F = zeros(popSize, d);
        for i = 1:popSize
            for j = 1:popSize
                if j == i, continue; end
                dist = norm(X(i,:) - X(j,:)) + epsilon;
                % Kütle çekim kuvveti
                F(i,:) = F(i,:) + rand*( M(j)* (X(j,:) - X(i,:)) * (Gt)/(dist) );
                % "rand" => rassallýk faktörü
            end
        end

        % 2d) Hýz ve konum güncelle
        for i = 1:popSize
            Ai = F(i,:) / (M(i) + epsilon);  % ivme
            % V(i) = rand * V(i) + Ai
            V(i,:) = rand(1,d) .* V(i,:) + Ai;

            newX = X(i,:) + V(i,:);

            % Short-selling yok => negatifleri 0'a çek, normalize
            newX(newX<0) = 0;
            s = sum(newX);
            if s == 0
                newX = rand(1,d);
            end
            newX = newX / sum(newX);

            X(i,:) = newX;
        end

        % 2e) Fitness'i güncelle
        for i = 1:popSize
            fitness(i) = objfun(X(i,:));
        end

        % 2f) En iyi ajaný güncelle
        [iterBestVal, iterBestIdx] = min(fitness);
        if iterBestVal < bestVal
            bestVal = iterBestVal;
            bestPos = X(iterBestIdx,:);
        end

        bestHistory(iter) = bestVal;
    end

    fOPT = bestVal;  % Negatif Sharpe
    xOPT = bestPos;  % En iyi aðýrlýklar
end
