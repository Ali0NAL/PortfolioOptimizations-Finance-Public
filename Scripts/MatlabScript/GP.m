%% GP.m
% Genetic Programming (GP) ile Sharpe Oranýný Maksimize Etme
% Negatif Sharpe oranýný minimize eder (short-selling yok, negatif aðýrlýklar 0'lanýr).

clc; clear; close all;

%% 1) Verileri Oku
specifiedSheetName = '1V24';
filename = 'Data/MatlabData/1v24/1v24DataEmerging.xlsx';
data = xlsread(filename, 1, 'A:W');  % n x d matris (n gözlem, d varlýk)

%% 2) GP Parametreleri
popSize        = 23;     % Popülasyon boyutu
maxGenerations = 1000;   % Maksimum jenerasyon
pCrossover     = 0.7;    % Crossover olasýlýðý
pMutation      = 0.1;    % Mutasyon olasýlýðý
tournamentSize = 3;      % Turnuva boyutu
elitismCount   = 1;      % Elit birey sayýsý
maxDepth       = 3;      % Rastgele aðaç oluþturmadaki maksimum derinlik

%% 3) GP'yi Çalýþtýr
[fOPT, xOPT, bestHistory] = gpAlgorithmSharpe(data, popSize, maxGenerations, ...
    pCrossover, pMutation, tournamentSize, elitismCount, maxDepth);

%% 4) Sonuçlarý Yazdýr
disp('Final Amaç Fonksiyonu Deðeri (Sharpe Oraný - Maksimize Edilen):');
disp(-fOPT);  % Negatif Sharpe minimize edildi, geri çevirerek gösteriyoruz
disp('Final En Ýyi Aðýrlýklar (xOPT):');
disp(xOPT);

%% 5) Ýyileþme Grafiði
figure;
plot(-bestHistory, 'LineWidth', 1.5);
xlabel('Jenerasyon');
ylabel('Sharpe Oraný');
title('GP Ýyileþme Grafiði (Sharpe Oraný)');
set(gcf,'color','white');

%% 6) Excel'e Kaydetme (xOPT ve kovaryans matrisi)
newExcelPath = 'Data/OutputData/DataEmergingOutput_GP.xlsx';

% Dosya yoksa oluþtur
if ~isfile(newExcelPath)
    writematrix([], newExcelPath);  
end

startRow = 1;
writematrix("xOPT", newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['A' num2str(startRow)]);
writematrix(xOPT, newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['B' num2str(startRow)]);

covGP = evalin('base','covMatrixGP');  % Workspace'ten kovaryans matrisi çek
startRow = startRow + size(xOPT,1) + 2;
writematrix("covMatrixGP", newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['A' num2str(startRow)]);
writematrix(covGP, newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['B' num2str(startRow)]);

disp(['xOPT ve kovaryans matrisi (covMatrixGP), Excel dosyasýna kaydedildi: ', newExcelPath]);

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%                Aþaðýda yerel (local) gpAlgorithmSharpe fonksiyonu       %
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
function [fOPT, xOPT, bestHistory] = gpAlgorithmSharpe(data, popSize, ...
    maxGenerations, pCrossover, pMutation, tournamentSize, elitismCount, maxDepth)

    [n, d] = size(data);
    mu = mean(data);     % Ortalama getiriler
    S  = cov(data);      % Kovaryans matrisi
    rf = 0.00;           % Risksiz faiz oraný
    assignin('base','covMatrixGP', S);  % Excel'e kaydetmek için workspace'e at

    % Negatif Sharpe Oraný (minimize edilecek)
    objfun = @(w) -((w * mu' - rf) / sqrt(w * S * w'));

    %% 1) Rastgele Baþlangýç Popülasyonu
    % Her birey, d boyutlu "aðaç dizisi" olsun. (Her varlýk için 1 aðaç.)
    population = cell(1, popSize);
    for i = 1:popSize
        individual.trees = cell(1, d);
        for dim = 1:d
            individual.trees{dim} = createRandomTree(maxDepth);
        end
        population{i} = individual;
    end

    % Her bireyin fitness'i
    fitness = zeros(popSize, 1);

    % Baþlangýç fitness hesapla
    for i = 1:popSize
        w = evaluateGPIndividual(population{i}, d);
        w(w < 0) = 0;        % short-selling yok => negatif 0'a
        s = sum(w);
        if s == 0
            w = rand(1,d);
            w = w / sum(w);
        else
            w = w / s;
        end
        fitness(i) = objfun(w);
    end

    % Popülasyondan en iyiyi bul
    [bestVal, bestIdx] = min(fitness);
    bestIndividual = population{bestIdx};
    bestHistory = zeros(maxGenerations,1);
    bestHistory(1) = bestVal;

    %% 2) GP Ana Döngüsü
    for gen = 2:maxGenerations

        newPopulation = cell(1, popSize);

        % 2a) Elitizm
        [sortedFitness, sortedIdx] = sort(fitness, 'ascend');
        for e = 1:elitismCount
            newPopulation{e} = population{sortedIdx(e)};
        end

        % 2b) Crossover + Mutasyon
        for k = (elitismCount+1):popSize
            % Turnuva seçimi
            p1 = tournamentSelectionGP(population, fitness, tournamentSize);
            p2 = tournamentSelectionGP(population, fitness, tournamentSize);

            % Çocuk oluþtur
            child = p1;
            if rand < pCrossover
                child = crossoverGP(p1, p2, d);
            end
            if rand < pMutation
                child = mutateGP(child, d, maxDepth, pMutation);
            end

            newPopulation{k} = child;
        end

        % Yeni popülasyon
        population = newPopulation;

        % 2c) Fitness Hesabý
        for i = 1:popSize
            w = evaluateGPIndividual(population{i}, d);
            w(w < 0) = 0;
            s = sum(w);
            if s == 0
                w = rand(1,d);
                w = w / sum(w);
            else
                w = w / s;
            end
            fitness(i) = objfun(w);
        end

        % En iyi çözüm güncelle
        [currBestVal, currBestIdx] = min(fitness);
        if currBestVal < bestVal
            bestVal = currBestVal;
            bestIndividual = population{currBestIdx};
        end

        bestHistory(gen) = bestVal;
    end

    %% 3) Sonuç
    xOPTraw = evaluateGPIndividual(bestIndividual, d);
    xOPTraw(xOPTraw < 0) = 0;
    if sum(xOPTraw) == 0
        xOPTraw = rand(1,d);
    end
    xOPT = xOPTraw / sum(xOPTraw);

    fOPT = bestVal;  % Negatif Sharpe

end

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%    Aþaðýda, GP aðaç yapýsý ve yardýmcý fonksiyonlar tanýmlanmýþtýr.     %
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

%% A) Rastgele Aðaç Oluþturma
function node = createRandomTree(maxDepth)
    % Basit örnek: +, -, * operatörleri; yapraklarda ise rastgele sabitler 0..9
    % maxDepth: aðacýn maksimum derinliði

    if maxDepth <= 1
        % Rastgele yaprak
        node.type = 'leaf';
        node.value = randi([0,9]);  % 0..9 sabit
    else
        % Rastgele karar ver => Operatör mü yoksa yaprak mý?
        if rand < 0.3
            % Yaprak
            node.type = 'leaf';
            node.value = randi([0,9]);
        else
            % Operatör düðüm
            node.type = 'node';
            ops = {'+','-','*'};
            node.op = ops{randi([1,numel(ops)])};
            node.left  = createRandomTree(maxDepth - 1);
            node.right = createRandomTree(maxDepth - 1);
        end
    end
end

%% B) Birey Deðerlendirme (aðaç dizisi -> aðýrlýk vektörü)
function w = evaluateGPIndividual(individual, d)
    w = zeros(1,d);
    for dim = 1:d
        tree = individual.trees{dim};
        val = evaluateTree(tree);
        w(dim) = val;
    end
end

%% C) Aðaç Deðerini Hesapla
function val = evaluateTree(node)
    % Basit operatör seti: +, -, *
    % Yaprakta value var

    try
        if strcmp(node.type, 'leaf')
            val = node.value;
        else
            leftVal  = evaluateTree(node.left);
            rightVal = evaluateTree(node.right);
            switch node.op
                case '+'
                    val = leftVal + rightVal;
                case '-'
                    val = leftVal - rightVal;
                case '*'
                    val = leftVal * rightVal;
                otherwise
                    val = 0;
            end
        end
    catch
        % Herhangi bir hata durumunda 0 döndür
        val = 0;
    end
end

%% D) Turnuva Seçimi
function winner = tournamentSelectionGP(population, fitness, tSize)
    popSize = numel(population);
    best = randi(popSize);
    for i = 2:tSize
        r = randi(popSize);
        if fitness(r) < fitness(best)
            best = r;
        end
    end
    winner = population{best};
end

%% E) Crossover (iki ebeveynin her varlýk aðacý için rastgele alt-aðaç deðiþimi)
function child = crossoverGP(p1, p2, d)
    child = p1;
    for dim = 1:d
        if rand < 0.5
            % Dim bazýnda aðaç deðiþimi
            child.trees{dim} = p2.trees{dim};
        end
    end
end

%% F) Mutasyon (rastgele alt-aðaç deðiþtirme)
function individual = mutateGP(ind, d, maxDepth, pMut)
    for dim = 1:d
        if rand < pMut
            % Rastgele noktadan itibaren aðaç tekrar oluþtur
            ind.trees{dim} = createRandomTree(maxDepth);
        end
    end
    individual = ind;
end
