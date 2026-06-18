%% TS.m
% Tabu Search (TS) ile Sharpe Oraný Maksimize Etme
% NOT: Short-selling (negatif aðýrlýk) yok => negatifleri 0'a çek, ardýndan sum=1'e normalize et.
% Excel okuma/yazma iþlemleri, diðer örneklerle ayný mantýkta tutulmuþtur.

clc; clear; close all;

%% 1) Verileri Oku
specifiedSheetName = '1V17';
filename = 'Data/MatlabData/1v17/1v17DataDeveloped.xlsx';
data = xlsread(filename, 1, 'A:W');  % n x d matris (n gözlem, d varlýk)

%% 2) TS Parametreleri
maxIter   = 1000;     % Maksimum iterasyon
tabuTenure = 23;      % Tabu listenin "hafýza" süresi
numNeighbors = 10;    % Her iterasyonda üretilecek komþu sayýsý
perturbSize = 0.1;    % Komþu üretirken uygulanacak maksimum deðiþim

%% 3) TS Algoritmasýný Çalýþtýr
[fOPT, xOPT, bestHistory] = tsAlgorithmSharpe(data, maxIter, tabuTenure, numNeighbors, perturbSize);

%% 4) Sonuçlarý Yazdýr
disp('Final Amaç Fonksiyonu Deðeri (Sharpe Oraný - Maksimize Edilen):');
disp(-fOPT);  % Negatif Sharpe minimize edildiði için tekrar -1 ile çeviriyoruz
disp('Final En Ýyi Aðýrlýklar (xOPT):');
disp(xOPT);

%% 5) Ýyileþme Grafiði
figure;
plot(-bestHistory, 'LineWidth', 1.5);
xlabel('Iterasyon');
ylabel('Sharpe Oraný');
title('Tabu Search (TS) Ýyileþme Grafiði (Sharpe Oraný)');
set(gcf,'color','white');

%% 6) Excel'e Kaydetme (xOPT ve kovaryans matrisi)
newExcelPath = 'Data/OutputData/DataDevelopedOutput_TS.xlsx';

% Dosya yoksa oluþtur
if ~isfile(newExcelPath)
    writematrix([], newExcelPath);  
end

startRow = 1;
writematrix("xOPT", newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['A' num2str(startRow)]);
writematrix(xOPT, newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['B' num2str(startRow)]);

covTS = evalin('base','covMatrixTS');  % base workspace'ten çek
startRow = startRow + size(xOPT,1) + 2;
writematrix("covMatrixTS", newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['A' num2str(startRow)]);
writematrix(covTS, newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['B' num2str(startRow)]);

disp(['xOPT ve kovaryans matrisi (covMatrixTS), Excel dosyasýna kaydedildi: ', newExcelPath]);

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%       Aþaðýda yerel (local) tsAlgorithmSharpe fonksiyonu               %
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
function [fOPT, xOPT, bestHistory] = tsAlgorithmSharpe(data, maxIter, tabuTenure, numNeighbors, perturbSize)
    [n, d] = size(data);
    mu = mean(data);     
    S  = cov(data);      
    rf = 0.00;           
    assignin('base','covMatrixTS', S);  % Excel'e kaydetmek için workspace'e at

    % Amaç Fonksiyonu = Negatif Sharpe Oraný
    objfun = @(w) -((w * mu' - rf) / sqrt(w * S * w'));

    %% 1) Rastgele Baþlangýç Çözümü
    currSol = rand(1,d);
    currSol = currSol / sum(currSol);
    currFit = objfun(currSol);

    bestSol = currSol;
    bestFit = currFit;

    bestHistory = zeros(maxIter,1);
    bestHistory(1) = bestFit;

    % Tabu list: buraya "hareket" veya "çözüm" kaydedebiliriz.
    % Basitçe son tabuTenure adet çözümü saklayabiliriz.
    % (Gerçek uygulamada "move" temelli tabu da kullanýlabilir.)
    tabuList = cell(tabuTenure, 1);
    tabuList{1} = currSol;

    % index pointer to insert next tabu
    tabuIndex = 1;

    %% 2) TS Ana Döngüsü
    for iter = 2:maxIter

        % 2a) Komþular Üret (numNeighbors kadar)
        neighbors = cell(numNeighbors,1);
        neighborsFit = zeros(numNeighbors,1);

        for k = 1:numNeighbors
            % Rastgele bir boyutu (veya birkaç boyutu) deðiþtir
            newSol = currSol;
            idx = randi(d);
            delta = (rand - 0.5) * 2 * perturbSize;  
            % perturbSize=0.1 => [-0.1..0.1] aralýðýnda deðiþiklik

            newSol(idx) = newSol(idx) + delta;

            % Short-selling yok => negatifleri 0 yap
            newSol(newSol<0) = 0;
            % Tümü 0 olursa kurtarmak için
            if sum(newSol) == 0
                newSol = rand(1,d);
            end
            newSol = newSol / sum(newSol);

            neighbors{k} = newSol;
            neighborsFit(k) = objfun(newSol);
        end

        % 2b) En iyi komþu'yu bul (tabu olmayan)
        % Tabu kontrol: eðer tabu listede varsa, atla
        [sortedFit, sortedIdx] = sort(neighborsFit, 'ascend'); 
        bestNeighbor = [];
        bestNeighborFit = inf;

        for k = 1:numNeighbors
            idxCandidate = sortedIdx(k);
            candidateSol = neighbors{idxCandidate};
            candidateFit = neighborsFit(idxCandidate);

            if ~isTabu(candidateSol, tabuList)
                bestNeighbor = candidateSol;
                bestNeighborFit = candidateFit;
                break;  % en iyi tabu-olmayaný bulduk
            end
        end

        % 2c) Eðer tüm komþular tabu ise, en iyi tabu komþu'yu seç (Aspiration kriteri)
        if isempty(bestNeighbor)
            bestNeighbor = neighbors{sortedIdx(1)};
            bestNeighborFit = neighborsFit(sortedIdx(1));
        end

        % 2d) Mevcut çözümü komþu ile güncelle
        currSol = bestNeighbor;
        currFit = bestNeighborFit;

        % 2e) Tabu list'e ekle
        tabuIndex = mod(tabuIndex, tabuTenure) + 1;
        tabuList{tabuIndex} = currSol;

        % 2f) Küresel en iyi güncelle
        if currFit < bestFit
            bestFit = currFit;
            bestSol = currSol;
        end

        bestHistory(iter) = bestFit;
    end

    fOPT = bestFit;   % Negatif Sharpe
    xOPT = bestSol;   % En iyi aðýrlýk vektörü

end

%% Yardýmcý fonksiyon: Çözüm tabu listede mi?
function tf = isTabu(candidate, tabuList)
    tf = false;
    for i = 1:numel(tabuList)
        if ~isempty(tabuList{i})
            % Basit yaklaþým: aynýlýk kontrolü (float hassasiyeti)
            if norm(tabuList{i} - candidate) < 1e-9
                tf = true;
                return;
            end
        end
    end
end
