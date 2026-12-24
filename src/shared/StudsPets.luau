--!strict
-- Mazlicci z plastovych kostek. Mrizka v mistnich souradnicich, celo k -Z.
-- Radek: nazev dilu, barva RGB, stred X, spodek Y, stred Z, sirka, vyska, hloubka.
local PetiStavba = require(script.Parent.PetiStavba)
local PetiBloomtail = require(script.Parent.PetiBloomtail)
local PetiCindrake = require(script.Parent.PetiCindrake)
local PetiDunerake = require(script.Parent.PetiDunerake)
local PetiFrostnip = require(script.Parent.PetiFrostnip)
local PetiMagmaw = require(script.Parent.PetiMagmaw)
local PetiMossback = require(script.Parent.PetiMossback)
local PetiPuddlefin = require(script.Parent.PetiPuddlefin)
local PetiVapurr = require(script.Parent.PetiVapurr)
local PetiVoltail = require(script.Parent.PetiVoltail)
local PetiZephyrl = require(script.Parent.PetiZephyrl)
local Studs = require(script.Parent.Studs)
local StudsPets = {}
local modely: { [string]: { { string | number } } } = {
	ohnivy = {
		{ "Paw", 0xBF3623, -2.35, 0, -2, 2.4, 2.6, 2.8 },
		{ "Paw", 0xBF3623, -2.35, 0, 3.8, 2.4, 2.6, 2.8 },
		{ "Toe", 0xFFAA35, -2.35, 0, -3.65, 2.18, 0.92, 0.6 },
		{ "Paw", 0xBF3623, 2.35, 0, -2, 2.4, 2.6, 2.8 },
		{ "Paw", 0xBF3623, 2.35, 0, 3.8, 2.4, 2.6, 2.8 },
		{ "Toe", 0xFFAA35, 2.35, 0, -3.65, 2.18, 0.92, 0.6 },
		{ "Body", 0xF77828, 0, 1.55, 1.45, 7, 5.6, 8.1 },
		{ "Chest", 0xFFF1CF, 0, 1.58, -2.86, 4.1, 3.8, 0.62 },
		{ "Head", 0xFFAA35, 0, 4, -1.55, 9, 6.35, 6.9 },
		{ "Crown", 0xFFAA35, 0, 10.35, -1.44, 7.4, 0.72, 5.62 },
		{ "Eye", 0x211B34, -2.61, 6.03, -5.16, 1.72, 2.48, 0.36 },
		{ "Iris", 0xFF9D29, -2.61, 6.09, -5.37, 1.42, 0.64, 0.12 },
		{ "Shine", 0xFFFEF3, -2.93, 7.5, -5.39, 0.7, 0.76, 0.14 },
		{ "Blush", 0xFB8876, -3.53, 5.36, -5.105, 1.46, 0.51, 0.22 },
		{ "Eye", 0x211B34, 2.61, 6.03, -5.16, 1.72, 2.48, 0.36 },
		{ "Iris", 0xFF9D29, 2.61, 6.09, -5.37, 1.42, 0.64, 0.12 },
		{ "Shine", 0xFFFEF3, 2.29, 7.5, -5.39, 0.7, 0.76, 0.14 },
		{ "Blush", 0xFB8876, 3.53, 5.36, -5.105, 1.46, 0.51, 0.22 },
		{ "Smile", 0x211B34, 0, 5.61, -5.17, 1.45, 0.42, 0.4 },
		{ "Smile", 0x211B34, -0.86, 5.96, -5.16, 0.4, 0.42, 0.4 },
		{ "Smile", 0x211B34, 0.86, 5.96, -5.16, 0.4, 0.42, 0.4 },
		{ "Mark", 0xFFF1CF, 0, 8.49, -5.11, 1, 1.58, 0.26 },
		{ "Mark", 0xFFF1CF, -1.14, 8.81, -5.11, 0.62, 0.75, 0.22 },
		{ "Mark", 0xFFF1CF, 1.14, 8.81, -5.11, 0.62, 0.75, 0.22 },
		{ "Wing", 0xD93422, -4.5, 3, 2, 2, 4, 4.3 },
		{ "Wing", 0xFF8324, -5.74, 4.3, 2.72, 1.56, 4.35, 3.25 },
		{ "Wing", 0xD93422, -7.03, 6, 3.43, 1.1, 4, 2.1 },
		{ "Wing", 0xFF8324, -4.84, 3.94, 4.54, 1.48, 1.67, 1.36 },
		{ "Ear", 0xC63826, -3.58, 10.05, 0.29, 1.68, 2.29, 1.97 },
		{ "Ear", 0xFFF1CF, -3.62, 12.34, 0.73, 1.3, 1.38, 1.37 },
		{ "Fang", 0xFFFEF3, -1.11, 5.5, -5.2, 0.53, 0.74, 0.46 },
		{ "Wing", 0xD93422, 4.5, 3, 2, 2, 4, 4.3 },
		{ "Wing", 0xFF8324, 5.74, 4.3, 2.72, 1.56, 4.35, 3.25 },
		{ "Wing", 0xD93422, 7.03, 6, 3.43, 1.1, 4, 2.1 },
		{ "Wing", 0xFF8324, 4.84, 3.94, 4.54, 1.48, 1.67, 1.36 },
		{ "Ear", 0xC63826, 3.58, 10.05, 0.29, 1.68, 2.29, 1.97 },
		{ "Ear", 0xFFF1CF, 3.62, 12.34, 0.73, 1.3, 1.38, 1.37 },
		{ "Fang", 0xFFFEF3, 1.11, 5.5, -5.2, 0.53, 0.74, 0.46 },
		{ "Crest", 0xEA3825, 0, 11, -0.36, 1.84, 2, 3.96 },
		{ "Crest", 0xFF7131, 0, 13, 0.44, 1.16, 1.34, 2.35 },
		{ "Tail", 0xD3381D, 0, 2.21, 6.7, 3.2, 2.57, 3.62 },
		{ "Tail", 0xF74D1B, 0, 3.41, 8.8, 2.38, 2.59, 2.47 },
		{ "Tail", 0xFFB733, 0, 5.98, 9.37, 1.64, 1.9, 1.65 },
	},
	vodni = {
		{ "Paw", 0x253884, -2.35, 0, -2, 2.4, 2.6, 2.8 },
		{ "Paw", 0x253884, -2.35, 0, 3.8, 2.4, 2.6, 2.8 },
		{ "Toe", 0x449FED, -2.35, 0, -3.65, 2.18, 0.92, 0.6 },
		{ "Paw", 0x253884, 2.35, 0, -2, 2.4, 2.6, 2.8 },
		{ "Paw", 0x253884, 2.35, 0, 3.8, 2.4, 2.6, 2.8 },
		{ "Toe", 0x449FED, 2.35, 0, -3.65, 2.18, 0.92, 0.6 },
		{ "Body", 0x274CAA, 0, 1.55, 1.45, 7, 5.6, 8.1 },
		{ "Chest", 0xFFF1CF, 0, 1.58, -2.86, 4.1, 3.8, 0.62 },
		{ "Head", 0x449FED, 0, 4, -1.55, 9, 6.35, 6.9 },
		{ "Crown", 0x449FED, 0, 10.35, -1.44, 7.4, 0.72, 5.62 },
		{ "Eye", 0x211B34, -2.61, 6.03, -5.16, 1.72, 2.48, 0.36 },
		{ "Iris", 0x33EDE1, -2.61, 6.09, -5.37, 1.42, 0.64, 0.12 },
		{ "Shine", 0xFFFEF3, -2.93, 7.5, -5.39, 0.7, 0.76, 0.14 },
		{ "Blush", 0xFB8876, -3.53, 5.36, -5.105, 1.46, 0.51, 0.22 },
		{ "Eye", 0x211B34, 2.61, 6.03, -5.16, 1.72, 2.48, 0.36 },
		{ "Iris", 0x33EDE1, 2.61, 6.09, -5.37, 1.42, 0.64, 0.12 },
		{ "Shine", 0xFFFEF3, 2.29, 7.5, -5.39, 0.7, 0.76, 0.14 },
		{ "Blush", 0xFB8876, 3.53, 5.36, -5.105, 1.46, 0.51, 0.22 },
		{ "Snout", 0xFFF1CF, 0, 5.1, -5.59, 3.38, 1.73, 1.24 },
		{ "Nose", 0x211B34, 0, 6.27, -6.26, 1.28, 0.8, 0.58 },
		{ "Smile", 0x253884, 0, 5.48, -6.24, 0.31, 0.81, 0.2 },
		{ "Mark", 0x89FFF1, 0, 8.44, -5.096, 1, 1.58, 0.26 },
		{ "Mark", 0x89FFF1, -1.14, 8.76, -5.096, 0.62, 0.75, 0.22 },
		{ "Mark", 0x89FFF1, 1.14, 8.76, -5.096, 0.62, 0.75, 0.22 },
		{ "Ear", 0x2858B4, -3.54, 9.57, -0.3, 2.45, 2.4, 2.42 },
		{ "Ear", 0x66EFE9, -3.54, 9.73, -1.56, 1.22, 1.91, 0.24 },
		{ "Ear", 0x2858B4, -4.02, 11.97, -0.07, 1.49, 0.94, 1.94 },
		{ "Wing", 0x377BCD, -3.95, 2.13, 0.1, 1.31, 2.8, 3.7 },
		{ "Whisker", 0xFFF1CF, -4, 4.94, -5.195, 2.64, 0.24, 0.42 },
		{ "Whisker", 0xFFF1CF, -4.38, 5.63, -5.195, 2.64, 0.24, 0.42 },
		{ "Ear", 0x2858B4, 3.54, 9.57, -0.3, 2.45, 2.4, 2.42 },
		{ "Ear", 0x66EFE9, 3.54, 9.73, -1.56, 1.22, 1.91, 0.24 },
		{ "Ear", 0x2858B4, 4.02, 11.97, -0.07, 1.49, 0.94, 1.94 },
		{ "Wing", 0x377BCD, 3.95, 2.13, 0.1, 1.31, 2.8, 3.7 },
		{ "Whisker", 0xFFF1CF, 4, 4.94, -5.195, 2.64, 0.24, 0.42 },
		{ "Whisker", 0xFFF1CF, 4.38, 5.63, -5.195, 2.64, 0.24, 0.42 },
		{ "Tail", 0x24408F, 0, 2, 6.5, 3.6, 2.85, 4 },
		{ "Tail", 0x3268CE, -1.56, 3, 8.25, 4.57, 2.89, 2.22 },
		{ "Tail", 0x46B6F1, -3.63, 4.42, 8.32, 2.37, 2.8, 2.05 },
		{ "Tail", 0x58ECD5, -4.88, 7.1, 8.24, 2.24, 2.55, 1.61 },
		{ "Tail", 0x58ECD5, -2.32, 7.1, 8.24, 2.24, 2.55, 1.61 },
	},
	zemni = {
		{ "Paw", 0x307050, -4.52, 0, -2.47, 2.95, 2.6, 2.8 },
		{ "Paw", 0x307050, -4.52, 0, 4.05, 2.95, 2.6, 2.8 },
		{ "Toe", 0x9CD65D, -4.52, 0, -4.12, 2.73, 0.92, 0.6 },
		{ "Paw", 0x307050, 4.52, 0, -2.47, 2.95, 2.6, 2.8 },
		{ "Paw", 0x307050, 4.52, 0, 4.05, 2.95, 2.6, 2.8 },
		{ "Toe", 0x9CD65D, 4.52, 0, -4.12, 2.73, 0.92, 0.6 },
		{ "Body", 0x498D59, 0, 1.55, 1.45, 7, 5.6, 8.1 },
		{ "Chest", 0xFFF1CF, 0, 1.58, -2.86, 4.1, 3.8, 0.62 },
		{ "Head", 0x9CD65D, 0, 1.94, -3.85, 8, 6.35, 6.9 },
		{ "Crown", 0x9CD65D, 0, 8.29, -3.74, 6.4, 0.72, 5.62 },
		{ "Eye", 0x211B34, -2.11, 3.97, -7.46, 1.72, 2.48, 0.36 },
		{ "Iris", 0xADDF4A, -2.11, 4.03, -7.67, 1.42, 0.64, 0.12 },
		{ "Shine", 0xFFFEF3, -2.43, 5.44, -7.69, 0.7, 0.76, 0.14 },
		{ "Blush", 0xFB8876, -3.03, 3.3, -7.405, 1.46, 0.51, 0.22 },
		{ "Eye", 0x211B34, 2.11, 3.97, -7.46, 1.72, 2.48, 0.36 },
		{ "Iris", 0xADDF4A, 2.11, 4.03, -7.67, 1.42, 0.64, 0.12 },
		{ "Shine", 0xFFFEF3, 1.79, 5.44, -7.69, 0.7, 0.76, 0.14 },
		{ "Blush", 0xFB8876, 3.03, 3.3, -7.405, 1.46, 0.51, 0.22 },
		{ "Smile", 0x211B34, 0, 3.55, -7.47, 1.45, 0.42, 0.4 },
		{ "Smile", 0x211B34, -0.86, 3.9, -7.46, 0.4, 0.42, 0.4 },
		{ "Smile", 0x211B34, 0.86, 3.9, -7.46, 0.4, 0.42, 0.4 },
		{ "Body", 0x865334, 0, 2.37, 2.41, 11, 4.49, 9.36 },
		{ "Body", 0xEFB765, 0, 4.08, 2.46, 12, 1, 10.27 },
		{ "Shell", 0x237554, 0, 5.08, 2.91, 10.79, 3.65, 8.92 },
		{ "Shell", 0x64B84A, 0, 8.73, 2.94, 7.72, 1.52, 6.2 },
		{ "Shell", 0x98DE57, -4.51, 7.2, 3, 1.85, 1.97, 3.1 },
		{ "Leaf", 0x55AD36, -1.65, 10.25, 3, 3, 1.39, 2.04 },
		{ "Leaf", 0x55AD36, -2.79, 11.64, 3, 2.43, 0.93, 2.04 },
		{ "Mark", 0x518E47, -1.12, 6.95, -7.4, 0.85, 0.82, 0.22 },
		{ "Shell", 0x98DE57, 4.51, 7.2, 3, 1.85, 1.97, 3.1 },
		{ "Leaf", 0xA0E748, 1.65, 10.25, 3, 3, 1.39, 2.04 },
		{ "Leaf", 0xA0E748, 2.79, 11.64, 3, 2.43, 0.93, 2.04 },
		{ "Mark", 0x518E47, 1.12, 6.95, -7.4, 0.85, 0.82, 0.22 },
	},
	vzdusny = {
		{ "Paw", 0x5576BE, -2.35, 0, -2, 2.4, 2.6, 2.8 },
		{ "Paw", 0x5576BE, -2.35, 0, 3.8, 2.4, 2.6, 2.8 },
		{ "Toe", 0xA3E5FD, -2.35, 0, -3.65, 2.18, 0.92, 0.6 },
		{ "Paw", 0x5576BE, 2.35, 0, -2, 2.4, 2.6, 2.8 },
		{ "Paw", 0x5576BE, 2.35, 0, 3.8, 2.4, 2.6, 2.8 },
		{ "Toe", 0xA3E5FD, 2.35, 0, -3.65, 2.18, 0.92, 0.6 },
		{ "Body", 0x7EBCE8, 0, 1.55, 1.45, 7, 5.6, 8.1 },
		{ "Chest", 0xFFF1CF, 0, 1.58, -2.86, 4.1, 3.8, 0.62 },
		{ "Head", 0xA3E5FD, 0, 4, -1.55, 9, 6.35, 6.9 },
		{ "Crown", 0xA3E5FD, 0, 10.35, -1.44, 7.4, 0.72, 5.62 },
		{ "Eye", 0x211B34, -2.61, 6.03, -5.16, 1.72, 2.48, 0.36 },
		{ "Iris", 0x6BCFFA, -2.61, 6.09, -5.37, 1.42, 0.64, 0.12 },
		{ "Shine", 0xFFFEF3, -2.93, 7.5, -5.39, 0.7, 0.76, 0.14 },
		{ "Blush", 0xFB8876, -3.53, 5.36, -5.105, 1.46, 0.51, 0.22 },
		{ "Eye", 0x211B34, 2.61, 6.03, -5.16, 1.72, 2.48, 0.36 },
		{ "Iris", 0x6BCFFA, 2.61, 6.09, -5.37, 1.42, 0.64, 0.12 },
		{ "Shine", 0xFFFEF3, 2.29, 7.5, -5.39, 0.7, 0.76, 0.14 },
		{ "Blush", 0xFB8876, 3.53, 5.36, -5.105, 1.46, 0.51, 0.22 },
		{ "Beak", 0xFFB733, 0, 5.93, -5.76, 1.68, 1.38, 1.56 },
		{ "Beak", 0xEE762A, 0, 5.53, -5.87, 0.89, 0.54, 0.91 },
		{ "Wing", 0x729ADF, -4.39, 3, 2, 2, 4, 4.3 },
		{ "Wing", 0xFFFEF3, -5.63, 4.3, 2.72, 1.56, 4.35, 3.25 },
		{ "Wing", 0x729ADF, -6.92, 6, 3.43, 1.1, 4, 2.1 },
		{ "Wing", 0xFFFEF3, -4.73, 3.94, 4.54, 1.48, 1.67, 1.36 },
		{ "Mask", 0xFFFEF3, -2.02, 5.33, -5.065, 3.98, 4.17, 0.16 },
		{ "Ear", 0x5269C5, -3.3, 9.93, -0.33, 2.72, 1.9, 3.2 },
		{ "Ear", 0x84CDEF, -4.36, 11.83, 0.41, 1.84, 2, 2 },
		{ "Brow", 0x5269C5, -2.81, 8.71, -5.26, 2.92, 0.55, 0.44 },
		{ "Wing", 0x729ADF, 4.39, 3, 2, 2, 4, 4.3 },
		{ "Wing", 0xFFFEF3, 5.63, 4.3, 2.72, 1.56, 4.35, 3.25 },
		{ "Wing", 0x729ADF, 6.92, 6, 3.43, 1.1, 4, 2.1 },
		{ "Wing", 0xFFFEF3, 4.73, 3.94, 4.54, 1.48, 1.67, 1.36 },
		{ "Mask", 0xFFFEF3, 2.02, 5.33, -5.065, 3.98, 4.17, 0.16 },
		{ "Ear", 0x5269C5, 3.3, 9.93, -0.33, 2.72, 1.9, 3.2 },
		{ "Ear", 0x84CDEF, 4.36, 11.83, 0.41, 1.84, 2, 2 },
		{ "Brow", 0x5269C5, 2.81, 8.71, -5.26, 2.92, 0.55, 0.44 },
		{ "Crest", 0xFFFEF3, 0, 11, -1, 2.49, 1.19, 3.61 },
	},
	para = {
		{ "Paw", 0x61409A, -2.35, 0, -2, 2.4, 2.6, 2.8 },
		{ "Paw", 0x61409A, -2.35, 0, 3.8, 2.4, 2.6, 2.8 },
		{ "Toe", 0xB994EE, -2.35, 0, -3.65, 2.18, 0.92, 0.6 },
		{ "Paw", 0x61409A, 2.35, 0, -2, 2.4, 2.6, 2.8 },
		{ "Paw", 0x61409A, 2.35, 0, 3.8, 2.4, 2.6, 2.8 },
		{ "Toe", 0xB994EE, 2.35, 0, -3.65, 2.18, 0.92, 0.6 },
		{ "Body", 0x9160D7, 0, 1.55, 1.45, 7, 5.6, 8.1 },
		{ "Chest", 0xFFF1CF, 0, 1.58, -2.86, 4.1, 3.8, 0.62 },
		{ "Head", 0xB994EE, 0, 4, -1.55, 9, 6.35, 6.9 },
		{ "Crown", 0xB994EE, 0, 10.35, -1.44, 7.4, 0.72, 5.62 },
		{ "Eye", 0x211B34, -2.61, 6.03, -5.16, 1.72, 2.48, 0.36 },
		{ "Iris", 0xFF954D, -2.61, 6.09, -5.37, 1.42, 0.64, 0.12 },
		{ "Shine", 0xFFFEF3, -2.93, 7.5, -5.39, 0.7, 0.76, 0.14 },
		{ "Blush", 0xFB8876, -3.53, 5.36, -5.105, 1.46, 0.51, 0.22 },
		{ "Eye", 0x211B34, 2.61, 6.03, -5.16, 1.72, 2.48, 0.36 },
		{ "Iris", 0xFF954D, 2.61, 6.09, -5.37, 1.42, 0.64, 0.12 },
		{ "Shine", 0xFFFEF3, 2.29, 7.5, -5.39, 0.7, 0.76, 0.14 },
		{ "Blush", 0xFB8876, 3.53, 5.36, -5.105, 1.46, 0.51, 0.22 },
		{ "Snout", 0xFFF1CF, 0, 5.1, -5.59, 3.38, 1.73, 1.24 },
		{ "Nose", 0x211B34, 0, 6.27, -6.26, 1.28, 0.8, 0.58 },
		{ "Smile", 0x61409A, 0, 5.48, -6.24, 0.31, 0.81, 0.2 },
		{ "Ear", 0x8054BE, -3.22, 10, -1.34, 2.45, 3, 2.42 },
		{ "Ear", 0xFF946E, -3.22, 10.16, -2.6, 1.22, 2.51, 0.24 },
		{ "Ear", 0x8054BE, -3.7, 13, -1.11, 1.49, 0.94, 1.94 },
		{ "Ruff", 0xFCD7F7, -3.26, 2.7, -2.66, 2.32, 1.9, 2.42 },
		{ "Ruff", 0xFFFEF3, -4.22, 3.19, -0.37, 2.26, 2.22, 2.18 },
		{ "Whisker", 0xFFF1CF, -4.45, 5.61, -5.195, 2.7, 0.28, 0.42 },
		{ "Ear", 0x8054BE, 3.22, 10, -1.34, 2.45, 3, 2.42 },
		{ "Ear", 0xFF946E, 3.22, 10.16, -2.6, 1.22, 2.51, 0.24 },
		{ "Ear", 0x8054BE, 3.7, 13, -1.11, 1.49, 0.94, 1.94 },
		{ "Ruff", 0xFCD7F7, 3.26, 2.7, -2.66, 2.32, 1.9, 2.42 },
		{ "Ruff", 0xFFFEF3, 4.22, 3.19, -0.37, 2.26, 2.22, 2.18 },
		{ "Whisker", 0xFFF1CF, 4.45, 5.61, -5.195, 2.7, 0.28, 0.42 },
		{ "Mark", 0xFF9137, 0, 8.49, -5.1, 1.17, 1.69, 0.32 },
		{ "Tail", 0x895DD2, -2.15, 2.44, 6.21, 3.1, 2.82, 3.31 },
		{ "Tail", 0xAE8FE9, -4.34, 3.53, 7.1, 2.37, 4.4, 2.29 },
		{ "Tail", 0xF4CCF5, -4.43, 7.3, 7.06, 3.43, 2.8, 3.17 },
		{ "Tail", 0xFFFEF3, -4.95, 10.1, 7.06, 2.38, 1.23, 2.2 },
	},
	lava = {
		{ "Body", 0xD03B20, 0, 1.55, 1.45, 7, 5.6, 8.1 },
		{ "Chest", 0xFFF1CF, 0, 1.58, -2.86, 4.1, 3.8, 0.62 },
		{ "Head", 0xFF9037, 0, 1.33, -2.7, 8, 6.35, 6.9 },
		{ "Crown", 0xFF9037, 0, 7.68, -2.59, 6.4, 0.72, 5.62 },
		{ "Eye", 0x211B34, -2.11, 3.36, -6.31, 1.72, 2.48, 0.36 },
		{ "Iris", 0xFFB733, -2.11, 3.42, -6.52, 1.42, 0.64, 0.12 },
		{ "Shine", 0xFFFEF3, -2.43, 4.83, -6.54, 0.7, 0.76, 0.14 },
		{ "Blush", 0xFB8876, -3.03, 2.69, -6.255, 1.46, 0.51, 0.22 },
		{ "Eye", 0x211B34, 2.11, 3.36, -6.31, 1.72, 2.48, 0.36 },
		{ "Iris", 0xFFB733, 2.11, 3.42, -6.52, 1.42, 0.64, 0.12 },
		{ "Shine", 0xFFFEF3, 1.79, 4.83, -6.54, 0.7, 0.76, 0.14 },
		{ "Blush", 0xFB8876, 3.03, 2.69, -6.255, 1.46, 0.51, 0.22 },
		{ "Smile", 0x211B34, 0, 2.94, -6.32, 1.45, 0.42, 0.4 },
		{ "Smile", 0x211B34, -0.86, 3.29, -6.31, 0.4, 0.42, 0.4 },
		{ "Smile", 0x211B34, 0.86, 3.29, -6.31, 0.4, 0.42, 0.4 },
		{ "Paw", 0x8A3426, -4.15, 0, -1.62, 2.45, 2.7, 1.94 },
		{ "Paw", 0x8A3426, -4.15, 0, 1.26, 2.45, 2.7, 1.94 },
		{ "Paw", 0x8A3426, -4.15, 0, 4.14, 2.45, 2.7, 1.94 },
		{ "Claw", 0xF24920, -5.5, 2.09, -3.3, 3.98, 3.92, 3.94 },
		{ "Claw", 0xFF8A1C, -4.38, 6.01, -3.95, 1.39, 2.02, 2.38 },
		{ "Claw", 0xFFB733, -6.82, 6.01, -3.95, 1.39, 2.02, 2.38 },
		{ "Paw", 0x8A3426, 4.15, 0, -1.62, 2.45, 2.7, 1.94 },
		{ "Paw", 0x8A3426, 4.15, 0, 1.26, 2.45, 2.7, 1.94 },
		{ "Paw", 0x8A3426, 4.15, 0, 4.14, 2.45, 2.7, 1.94 },
		{ "Claw", 0xF24920, 5.5, 2.09, -3.3, 3.98, 3.92, 3.94 },
		{ "Claw", 0xFF8A1C, 4.38, 6.01, -3.95, 1.39, 2.02, 2.38 },
		{ "Claw", 0xFFB733, 6.82, 6.01, -3.95, 1.39, 2.02, 2.38 },
		{ "Shell", 0x463345, 0, 6.23, 2.53, 9, 1.3, 7.9 },
		{ "Shell", 0xFF5E13, 0, 7.53, 2.53, 8.29, 0.42, 7.33 },
		{ "Shell", 0x463345, 0, 7.95, 2.53, 7.31, 1.3, 6.4 },
		{ "Shell", 0xFF5E13, 0, 9.25, 2.53, 6.6, 0.42, 5.83 },
		{ "Shell", 0x463345, 0, 9.67, 2.53, 5.62, 1.3, 4.9 },
		{ "Shell", 0xFF5E13, 0, 10.97, 2.53, 4.91, 0.42, 4.33 },
		{ "Flame", 0xFFB733, 0, 11.39, 2.7, 2.62, 1.26, 2.77 },
		{ "Flame", 0xFC5223, 0.39, 12.65, 2.85, 1.37, 1.54, 1.38 },
	},
	blesk = {
		{ "Paw", 0x3B285F, -2.35, 0, -2, 2.4, 2.6, 2.8 },
		{ "Paw", 0x3B285F, -2.35, 0, 3.8, 2.4, 2.6, 2.8 },
		{ "Toe", 0xFFCF43, -2.35, 0, -3.65, 2.18, 0.92, 0.6 },
		{ "Paw", 0x3B285F, 2.35, 0, -2, 2.4, 2.6, 2.8 },
		{ "Paw", 0x3B285F, 2.35, 0, 3.8, 2.4, 2.6, 2.8 },
		{ "Toe", 0xFFCF43, 2.35, 0, -3.65, 2.18, 0.92, 0.6 },
		{ "Body", 0x433378, 0, 1.55, 1.45, 7, 5.6, 8.1 },
		{ "Chest", 0xFFF1CF, 0, 1.58, -2.86, 4.1, 3.8, 0.62 },
		{ "Head", 0xFFCF43, 0, 4, -1.55, 8, 6.35, 6.9 },
		{ "Crown", 0xFFCF43, 0, 10.35, -1.44, 6.4, 0.72, 5.62 },
		{ "Eye", 0x211B34, -2.11, 6.03, -5.16, 1.72, 2.48, 0.36 },
		{ "Iris", 0xAC80F9, -2.11, 6.09, -5.37, 1.42, 0.64, 0.12 },
		{ "Shine", 0xFFFEF3, -2.43, 7.5, -5.39, 0.7, 0.76, 0.14 },
		{ "Blush", 0xFB8876, -3.03, 5.36, -5.105, 1.46, 0.51, 0.22 },
		{ "Eye", 0x211B34, 2.11, 6.03, -5.16, 1.72, 2.48, 0.36 },
		{ "Iris", 0xAC80F9, 2.11, 6.09, -5.37, 1.42, 0.64, 0.12 },
		{ "Shine", 0xFFFEF3, 1.79, 7.5, -5.39, 0.7, 0.76, 0.14 },
		{ "Blush", 0xFB8876, 3.03, 5.36, -5.105, 1.46, 0.51, 0.22 },
		{ "Smile", 0x211B34, 0, 5.61, -5.17, 1.45, 0.42, 0.4 },
		{ "Smile", 0x211B34, -0.86, 5.96, -5.16, 0.4, 0.42, 0.4 },
		{ "Smile", 0x211B34, 0.86, 5.96, -5.16, 0.4, 0.42, 0.4 },
		{ "Ear", 0xF99C2E, -3.14, 9.81, -0.74, 2.45, 2.32, 2.42 },
		{ "Ear", 0x583785, -3.14, 9.97, -2, 1.22, 1.83, 0.24 },
		{ "Ear", 0xF99C2E, -3.62, 12.13, -0.51, 1.49, 0.94, 1.94 },
		{ "Wing", 0xFFEB5A, -4.33, 3, 1.5, 1.69, 4.59, 2.38 },
		{ "Wing", 0x403263, -4.33, 7.59, 1.5, 1.69, 0.86, 2.44 },
		{ "Wing", 0xFCA620, -5.95, 4.47, 1.5, 1.69, 4.02, 2.38 },
		{ "Wing", 0x403263, -5.95, 8.49, 1.5, 1.69, 0.86, 2.44 },
		{ "Wing", 0xFFEB5A, -7.57, 5.94, 1.5, 1.69, 3.45, 2.38 },
		{ "Wing", 0x403263, -7.57, 9.39, 1.5, 1.69, 0.86, 2.44 },
		{ "Ear", 0xF99C2E, 3.14, 9.81, -0.74, 2.45, 2.32, 2.42 },
		{ "Ear", 0x583785, 3.14, 9.97, -2, 1.22, 1.83, 0.24 },
		{ "Ear", 0xF99C2E, 3.62, 12.13, -0.51, 1.49, 0.94, 1.94 },
		{ "Wing", 0xFFEB5A, 4.33, 3, 1.5, 1.69, 4.59, 2.38 },
		{ "Wing", 0x403263, 4.33, 7.59, 1.5, 1.69, 0.86, 2.44 },
		{ "Wing", 0xFCA620, 5.95, 4.47, 1.5, 1.69, 4.02, 2.38 },
		{ "Wing", 0x403263, 5.95, 8.49, 1.5, 1.69, 0.86, 2.44 },
		{ "Wing", 0xFFEB5A, 7.57, 5.94, 1.5, 1.69, 3.45, 2.38 },
		{ "Wing", 0x403263, 7.57, 9.39, 1.5, 1.69, 0.86, 2.44 },
		{ "Bolt", 0xFF8A17, 0.47, 11, -1.4, 1.57, 1.63, 1.82 },
		{ "Bolt", 0xFF8A17, 0, 12.63, -1.4, 2.75, 0.72, 1.82 },
		{ "Bolt", 0xFF8A17, -0.58, 13.35, -1.4, 1.58, 1.39, 1.82 },
	},
	priroda = {
		{ "Paw", 0x24764F, -2.35, 0, -2, 2.4, 2.6, 2.8 },
		{ "Paw", 0x24764F, -2.35, 0, 3.8, 2.4, 2.6, 2.8 },
		{ "Toe", 0x89E9B8, -2.35, 0, -3.65, 2.18, 0.92, 0.6 },
		{ "Paw", 0x24764F, 2.35, 0, -2, 2.4, 2.6, 2.8 },
		{ "Paw", 0x24764F, 2.35, 0, 3.8, 2.4, 2.6, 2.8 },
		{ "Toe", 0x89E9B8, 2.35, 0, -3.65, 2.18, 0.92, 0.6 },
		{ "Body", 0x168E74, 0, 1.55, 1.45, 7, 5.6, 8.1 },
		{ "Chest", 0xFFF1CF, 0, 1.58, -2.86, 4.1, 3.8, 0.62 },
		{ "Head", 0x89E9B8, 0, 3.28, -1.55, 9, 6.35, 6.9 },
		{ "Crown", 0x89E9B8, 0, 9.63, -1.44, 7.4, 0.72, 5.62 },
		{ "Eye", 0x211B34, -2.61, 5.31, -5.16, 1.72, 2.48, 0.36 },
		{ "Iris", 0x93D74A, -2.61, 5.37, -5.37, 1.42, 0.64, 0.12 },
		{ "Shine", 0xFFFEF3, -2.93, 6.78, -5.39, 0.7, 0.76, 0.14 },
		{ "Blush", 0xFB8876, -3.53, 4.64, -5.105, 1.46, 0.51, 0.22 },
		{ "Eye", 0x211B34, 2.61, 5.31, -5.16, 1.72, 2.48, 0.36 },
		{ "Iris", 0x93D74A, 2.61, 5.37, -5.37, 1.42, 0.64, 0.12 },
		{ "Shine", 0xFFFEF3, 2.29, 6.78, -5.39, 0.7, 0.76, 0.14 },
		{ "Blush", 0xFB8876, 3.53, 4.64, -5.105, 1.46, 0.51, 0.22 },
		{ "Snout", 0xFFF1CF, 0, 4.38, -5.59, 3.38, 1.73, 1.24 },
		{ "Nose", 0x211B34, 0, 5.55, -6.26, 1.28, 0.8, 0.58 },
		{ "Smile", 0x24764F, 0, 4.76, -6.24, 0.31, 0.81, 0.2 },
		{ "Ear", 0x148668, -2.11, 9.92, -0.42, 2.45, 3.97, 2.42 },
		{ "Ear", 0xB3F25A, -2.11, 10.08, -1.68, 1.22, 3.48, 0.24 },
		{ "Ear", 0x148668, -2.59, 13.89, -0.19, 1.49, 0.94, 1.94 },
		{ "Leaf", 0x6EC13D, -3.96, 2.43, -0.87, 2.7, 1.93, 4.4 },
		{ "Leaf", 0x96D94B, -5.44, 4.36, -0.87, 1.4, 1.36, 3.31 },
		{ "Petal", 0xF96086, 2.08, 9.5, -5.19, 1.42, 1.39, 0.83 },
		{ "Petal", 0xFF85A0, 3.23, 8.35, -5.15, 1.48, 1.41, 0.84 },
		{ "Ear", 0x148668, 2.11, 9.92, -0.42, 2.45, 3.97, 2.42 },
		{ "Ear", 0xB3F25A, 2.11, 10.08, -1.68, 1.22, 3.48, 0.24 },
		{ "Ear", 0x148668, 2.59, 13.89, -0.19, 1.49, 0.94, 1.94 },
		{ "Leaf", 0x6EC13D, 3.96, 2.43, -0.87, 2.7, 1.93, 4.4 },
		{ "Leaf", 0x96D94B, 5.44, 4.36, -0.87, 1.4, 1.36, 3.31 },
		{ "Petal", 0xF96086, 4.38, 9.5, -5.19, 1.42, 1.39, 0.83 },
		{ "Petal", 0xFF85A0, 3.23, 10.65, -5.15, 1.48, 1.41, 0.84 },
		{ "Pollen", 0xFFB733, 3.23, 9.5, -5.5, 1.33, 1.48, 0.8 },
		{ "Tail", 0xFFF1CF, 0, 3.4, 5.64, 3.47, 3, 2.25 },
	},
	led = {
		{ "Body", 0x71A9E9, 0, 1.55, 1.45, 7, 5.6, 8.1 },
		{ "Chest", 0xFFF1CF, 0, 1.58, -2.86, 4.1, 3.8, 0.62 },
		{ "Head", 0xC1F4FF, 0, 2.04, -2.27, 9, 6.35, 6.9 },
		{ "Crown", 0xC1F4FF, 0, 8.39, -2.16, 7.4, 0.72, 5.62 },
		{ "Eye", 0x211B34, -2.61, 4.07, -5.88, 1.72, 2.48, 0.36 },
		{ "Iris", 0x506DE4, -2.61, 4.13, -6.09, 1.42, 0.64, 0.12 },
		{ "Shine", 0xFFFEF3, -2.93, 5.54, -6.11, 0.7, 0.76, 0.14 },
		{ "Blush", 0xFB8876, -3.53, 3.4, -5.825, 1.46, 0.51, 0.22 },
		{ "Eye", 0x211B34, 2.61, 4.07, -5.88, 1.72, 2.48, 0.36 },
		{ "Iris", 0x506DE4, 2.61, 4.13, -6.09, 1.42, 0.64, 0.12 },
		{ "Shine", 0xFFFEF3, 2.29, 5.54, -6.11, 0.7, 0.76, 0.14 },
		{ "Blush", 0xFB8876, 3.53, 3.4, -5.825, 1.46, 0.51, 0.22 },
		{ "Snout", 0xFFF1CF, 0, 3.14, -6.31, 3.38, 1.73, 1.24 },
		{ "Nose", 0x211B34, 0, 4.31, -6.98, 1.28, 0.8, 0.58 },
		{ "Smile", 0x437FC7, 0, 3.52, -6.96, 0.31, 0.81, 0.2 },
		{ "Body", 0xD1FAFF, 0, 0, 1, 6.78, 2.8, 8.5 },
		{ "Wing", 0x529AE3, -4.15, 0.42, -0.75, 2.6, 1.61, 4.86 },
		{ "Wing", 0x93EBF6, -5.79, 1, -1.79, 1.34, 1.21, 3.48 },
		{ "Ear", 0x3B88E4, -4, 7.12, -0.22, 2.34, 2.67, 1.92 },
		{ "Ear", 0x8EE9FF, -5.27, 8.96, -0.27, 1.13, 1.98, 1.21 },
		{ "Tail", 0x4F90E1, -1.52, 3.46, 7.37, 2.92, 2.18, 2.14 },
		{ "Tail", 0x7CE8FF, -2.48, 5.64, 7.42, 1.84, 1.27, 2.06 },
		{ "Wing", 0x529AE3, 4.15, 0.42, -0.75, 2.6, 1.61, 4.86 },
		{ "Wing", 0x93EBF6, 5.79, 1, -1.79, 1.34, 1.21, 3.48 },
		{ "Ear", 0x3B88E4, 4, 7.12, -0.22, 2.34, 2.67, 1.92 },
		{ "Ear", 0x8EE9FF, 5.27, 8.96, -0.27, 1.13, 1.98, 1.21 },
		{ "Tail", 0x4F90E1, 1.52, 3.46, 7.37, 2.92, 2.18, 2.14 },
		{ "Tail", 0x7CE8FF, 2.48, 5.64, 7.42, 1.84, 1.27, 2.06 },
		{ "Tail", 0x367DD9, 0, 1.22, 6.05, 3.61, 2.8, 3.05 },
		{ "Crystal", 0x55B6F4, -1.41, 9.11, -2.16, 1.22, 1.86, 1.66 },
		{ "Crystal", 0x8EDBFF, 0, 9.11, -2.16, 1.22, 3.14, 1.66 },
		{ "Crystal", 0x55B6F4, 1.41, 9.11, -2.16, 1.22, 1.86, 1.66 },
	},
	pisek = {
		{ "Paw", 0x8D4833, -2.35, 0, -2, 2.4, 2.6, 2.8 },
		{ "Paw", 0x8D4833, -2.35, 0, 3.8, 2.4, 2.6, 2.8 },
		{ "Toe", 0xF5B34C, -2.35, 0, -3.65, 2.18, 0.92, 0.6 },
		{ "Paw", 0x8D4833, 2.35, 0, -2, 2.4, 2.6, 2.8 },
		{ "Paw", 0x8D4833, 2.35, 0, 3.8, 2.4, 2.6, 2.8 },
		{ "Toe", 0xF5B34C, 2.35, 0, -3.65, 2.18, 0.92, 0.6 },
		{ "Body", 0xDB822C, 0, 1.55, 1.45, 7, 5.6, 8.1 },
		{ "Chest", 0xFFF1CF, 0, 1.58, -2.86, 4.1, 3.8, 0.62 },
		{ "Head", 0xF5B34C, 0, 3.49, -1.55, 9, 6.35, 6.9 },
		{ "Crown", 0xF5B34C, 0, 9.84, -1.44, 7.4, 0.72, 5.62 },
		{ "Eye", 0x211B34, -2.61, 5.52, -5.16, 1.72, 2.48, 0.36 },
		{ "Iris", 0x7CCBDD, -2.61, 5.58, -5.37, 1.42, 0.64, 0.12 },
		{ "Shine", 0xFFFEF3, -2.93, 6.99, -5.39, 0.7, 0.76, 0.14 },
		{ "Blush", 0xFB8876, -3.53, 4.85, -5.105, 1.46, 0.51, 0.22 },
		{ "Eye", 0x211B34, 2.61, 5.52, -5.16, 1.72, 2.48, 0.36 },
		{ "Iris", 0x7CCBDD, 2.61, 5.58, -5.37, 1.42, 0.64, 0.12 },
		{ "Shine", 0xFFFEF3, 2.29, 6.99, -5.39, 0.7, 0.76, 0.14 },
		{ "Blush", 0xFB8876, 3.53, 4.85, -5.105, 1.46, 0.51, 0.22 },
		{ "Snout", 0xFFF1CF, 0, 4.59, -5.59, 3.38, 1.73, 1.24 },
		{ "Nose", 0x211B34, 0, 5.76, -6.26, 1.28, 0.8, 0.58 },
		{ "Smile", 0x8D4833, 0, 4.97, -6.24, 0.31, 0.81, 0.2 },
		{ "Mark", 0xAC5229, 0, 8.13, -5.096, 1, 1.58, 0.26 },
		{ "Mark", 0xAC5229, -1.14, 8.45, -5.096, 0.62, 0.75, 0.22 },
		{ "Mark", 0xAC5229, 1.14, 8.45, -5.096, 0.62, 0.75, 0.22 },
		{ "Ear", 0xBD652D, -3.52, 9.59, -0.84, 2.45, 4.45, 2.42 },
		{ "Ear", 0xFFE29C, -3.52, 9.75, -2.1, 1.22, 3.96, 0.24 },
		{ "Ear", 0xBD652D, -4, 14.04, -0.61, 1.49, 0.94, 1.94 },
		{ "Ear", 0x693B2F, -4, 14.98, -0.61, 1.49, 0.62, 1.94 },
		{ "Ruff", 0xFFF1CF, -4.22, 4.5, -3.44, 2.5, 1.58, 2.82 },
		{ "Ruff", 0xFFFEF3, -5.44, 5.61, -3.51, 1.48, 1.19, 2.32 },
		{ "Ear", 0xBD652D, 3.52, 9.59, -0.84, 2.45, 4.45, 2.42 },
		{ "Ear", 0xFFE29C, 3.52, 9.75, -2.1, 1.22, 3.96, 0.24 },
		{ "Ear", 0xBD652D, 4, 14.04, -0.61, 1.49, 0.94, 1.94 },
		{ "Ear", 0x693B2F, 4, 14.98, -0.61, 1.49, 0.62, 1.94 },
		{ "Ruff", 0xFFF1CF, 4.22, 4.5, -3.44, 2.5, 1.58, 2.82 },
		{ "Ruff", 0xFFFEF3, 5.44, 5.61, -3.51, 1.48, 1.19, 2.32 },
		{ "Tail", 0xBA672B, 2.36, 2.3, 6.28, 4.68, 2.68, 3.05 },
		{ "Tail", 0xE58F3A, 4.53, 4.82, 6.09, 3.44, 1.33, 3.34 },
		{ "Tail", 0x743C27, 4.95, 6.15, 6.09, 3.11, 1.33, 3.07 },
		{ "Tail", 0xFFE8B1, 5.37, 7.48, 6.09, 2.78, 1.33, 2.8 },
		{ "Tail", 0xFFF4D8, 5.79, 8.81, 6.09, 2.45, 1.33, 2.53 },
	},
}

-- Dily, ktere ma navic jen dospely (faze 3): rohy, plamen, ploutev, strom na krunyri, parohy, druhy ocas.
-- Stejna mrizka jako modely. Jmeno urcuje, s cim se dil hybe (client/PohybMazlicka): Horn, Crest, Petal a Fang
-- s hlavou, Tail s ocasem, Wing s kridlem, Spine, Shell, Leaf, Ruff a Flame stoji s telem. Flame a Bolt sviti.
local dospeli: { [string]: { { string | number } } } = {
	["ohnivy"] = {
		{"Horn", 0xFFF1CF, -2.2, 11.07, -1.44, 1.1, 2.1, 1.1},
		{"Horn", 0xFFFEF3, -2.2, 13.17, -1.1, 0.7, 1.5, 0.7},
		{"Horn", 0xFFF1CF, 2.2, 11.07, -1.44, 1.1, 2.1, 1.1},
		{"Horn", 0xFFFEF3, 2.2, 13.17, -1.1, 0.7, 1.5, 0.7},
		{"Spine", 0xEA3825, 0, 7.15, 2.9, 1.5, 1.7, 1.7},
		{"Flame", 0xFFB733, 0, 8.85, 3.1, 0.9, 1.3, 1},
		{"Spine", 0xFF7131, 0, 7.15, 4.8, 1.3, 1.2, 1.3},
		{"Flame", 0xFFE066, 0, 8.35, 4.9, 0.7, 0.9, 0.7},
		{"Tail", 0xFF7131, -1.05, 5.4, 9.5, 0.8, 1.5, 1.2},
		{"Tail", 0xFF7131, 1.05, 5.4, 9.5, 0.8, 1.5, 1.2},
		{"Tail", 0xFFE066, 0, 7.88, 9.5, 1, 1.5, 1},
		{"Wing", 0xFFB733, -7.95, 8.4, 3.9, 0.8, 3, 1.4},
		{"Wing", 0xFFB733, 7.95, 8.4, 3.9, 0.8, 3, 1.4},
	},
	["vodni"] = {
		{"Spine", 0x377BCD, 0, 7.15, 3.2, 0.9, 3.4, 3.6},
		{"Spine", 0x46B6F1, 0, 10.55, 3.9, 0.75, 2.2, 2.4},
		{"Spine", 0x58ECD5, 0, 12.75, 4.5, 0.6, 1.5, 1.3},
		{"Crest", 0x46B6F1, 0, 11.07, -1.3, 1.1, 1.4, 3},
		{"Crest", 0x58ECD5, 0, 12.47, -0.6, 0.9, 1, 1.8},
		{"Wing", 0x46B6F1, -5.1, 2.5, 1.3, 1.2, 2.2, 3},
		{"Wing", 0x58ECD5, -6.1, 3, 2.2, 0.9, 1.8, 2},
		{"Wing", 0x46B6F1, 5.1, 2.5, 1.3, 1.2, 2.2, 3},
		{"Wing", 0x58ECD5, 6.1, 3, 2.2, 0.9, 1.8, 2},
	},
	["zemni"] = {
		{"Horn", 0x518E47, 0, 9.01, -3.74, 1.6, 1.1, 1.6},
		{"Horn", 0x98DE57, 0, 10.11, -3.74, 0.9, 0.7, 0.9},
		-- Na krunyri vyrostl strom
		{"Leaf", 0x865334, 0, 10.25, 3, 1.3, 2.7, 1.3},
		{"Leaf", 0x3F8F34, 0, 12.8, 3, 5.4, 1.5, 4.8},
		{"Leaf", 0x6EC13D, 0, 14.3, 3, 3.8, 1.3, 3.4},
		{"Leaf", 0xA0E748, 0, 15.6, 3, 1.9, 0.8, 1.7},
		{"Leaf", 0xFF85A0, 1.7, 13.7, 0.75, 0.9, 0.9, 0.7},
		{"Leaf", 0xFF85A0, -1.9, 13.2, 0.7, 0.8, 0.8, 0.7},
		{"Shell", 0xEFB765, -4.3, 5.9, -0.9, 1.5, 1.5, 1.6},
		{"Shell", 0xEFB765, 4.3, 5.9, -0.9, 1.5, 1.5, 1.6},
		{"Shell", 0xEFB765, -4.3, 5.9, 6.6, 1.5, 1.5, 1.6},
		{"Shell", 0xEFB765, 4.3, 5.9, 6.6, 1.5, 1.5, 1.6},
	},
	["vzdusny"] = {
		{"Tail", 0x729ADF, 0, 3.2, 6.2, 3.2, 1.2, 2.6},
		{"Tail", 0xFFFEF3, -1.7, 3.5, 8.3, 1.3, 0.9, 2.6},
		{"Tail", 0xFFFEF3, 1.7, 3.5, 8.3, 1.3, 0.9, 2.6},
		{"Tail", 0x5269C5, 0, 3.7, 8.9, 1.4, 0.9, 3.4},
		{"Crest", 0x84CDEF, 0, 12.19, -0.4, 1.5, 1.5, 2.2},
		{"Crest", 0x5269C5, 0, 13.69, 0.3, 0.9, 1.1, 1.2},
		{"Ruff", 0xFFFEF3, -2.7, 4.7, -2.7, 2, 1.7, 1.5},
		{"Ruff", 0xFFFEF3, 2.7, 4.7, -2.7, 2, 1.7, 1.5},
		{"Wing", 0xFFFEF3, -7.9, 8.2, 4, 0.9, 3.2, 1.5},
		{"Wing", 0xFFFEF3, 7.9, 8.2, 4, 0.9, 3.2, 1.5},
	},
	["para"] = {
		{"Tail", 0x895DD2, 2.15, 2.44, 6.21, 3.1, 2.82, 3.31},
		{"Tail", 0xAE8FE9, 4.34, 3.53, 7.1, 2.37, 4.4, 2.29},
		{"Tail", 0xF4CCF5, 4.43, 7.3, 7.06, 3.43, 2.8, 3.17},
		{"Tail", 0xFFFEF3, 4.95, 10.1, 7.06, 2.38, 1.23, 2.2},
		{"Crest", 0xFCD7F7, 0, 11.07, -1, 2.3, 1.2, 2.2},
		{"Crest", 0xFFFEF3, 0.4, 12.27, -0.8, 1.3, 0.9, 1.3},
		{"Ruff", 0xFFFEF3, 0, 4.4, -3.3, 3.4, 1.7, 1.2},
		{"Spine", 0xFCD7F7, 0, 7.15, 3.5, 2.6, 1.1, 2.4},
	},
	["lava"] = {
		{"Horn", 0x463345, -2.7, 8.4, -2.4, 1.6, 2, 1.6},
		{"Horn", 0xFFB733, -3, 10.4, -2.4, 1, 1.6, 1},
		{"Horn", 0x463345, 2.7, 8.4, -2.4, 1.6, 2, 1.6},
		{"Horn", 0xFFB733, 3, 10.4, -2.4, 1, 1.6, 1},
		{"Shell", 0x463345, -4.6, 7.4, 2.53, 1.8, 1.6, 2},
		{"Flame", 0xFF8A1C, -4.9, 9, 2.53, 1, 1.1, 1.1},
		{"Shell", 0x463345, 4.6, 7.4, 2.53, 1.8, 1.6, 2},
		{"Flame", 0xFF8A1C, 4.9, 9, 2.53, 1, 1.1, 1.1},
		{"Flame", 0xFFE066, -0.7, 12.65, 2.3, 0.9, 1.2, 0.9},
		{"Flame", 0xFFE066, 0.3, 14.19, 2.85, 0.8, 1, 0.8},
	},
	["blesk"] = {
		{"Tail", 0x433378, 0, 2.6, 6.2, 1.8, 1.8, 1.8},
		{"Tail", 0xFFCF43, 0.8, 3.8, 7.6, 1.8, 1.7, 1.8},
		{"Tail", 0xFFCF43, -0.5, 5.3, 8.5, 2.4, 1.3, 1.6},
		{"Tail", 0xFFEB5A, -1.4, 6.4, 8.9, 1.5, 2.4, 1.4},
		{"Bolt", 0xFFEB5A, -0.9, 14.74, -1.4, 0.8, 1.2, 1.2},
		{"Spine", 0xFCA620, 0.3, 7.15, 3.2, 1.3, 1.7, 1.5},
		{"Spine", 0xFFEB5A, -0.3, 8.7, 3.5, 1.7, 0.8, 1.2},
		{"Spine", 0xFCA620, 0, 7.15, 4.9, 1.1, 1.1, 1.1},
	},
	["priroda"] = {
		{"Petal", 0xFFD34D, -2.08, 9.5, -5.19, 1.42, 1.39, 0.83},
		{"Petal", 0xFFE88A, -3.23, 8.35, -5.15, 1.48, 1.41, 0.84},
		{"Petal", 0xFFD34D, -4.38, 9.5, -5.19, 1.42, 1.39, 0.83},
		{"Petal", 0xFFE88A, -3.23, 10.65, -5.15, 1.48, 1.41, 0.84},
		{"Pollen", 0xF96086, -3.23, 9.5, -5.5, 1.33, 1.48, 0.8},
		{"Tail", 0xF96086, 0, 6.4, 5.9, 2.6, 2.2, 1},
		{"Tail", 0xFFB733, 0, 7, 6.5, 1.1, 1, 0.4},
		-- Kvetouci parohy
		{"Horn", 0x8A5A38, -3.95, 9.4, -0.9, 0.9, 4, 0.9},
		{"Horn", 0x8A5A38, -5.1, 11.6, -0.9, 1.6, 0.8, 0.8},
		{"Horn", 0xA87246, -5.6, 12.2, -0.9, 0.7, 2.3, 0.7},
		{"Petal", 0xFF85A0, -5.6, 14.4, -0.9, 1.2, 0.8, 1.2},
		{"Horn", 0x8A5A38, 3.95, 9.4, -0.9, 0.9, 4, 0.9},
		{"Horn", 0x8A5A38, 5.1, 11.6, -0.9, 1.6, 0.8, 0.8},
		{"Horn", 0xA87246, 5.6, 12.2, -0.9, 0.7, 2.3, 0.7},
		{"Petal", 0xFF85A0, 5.6, 14.4, -0.9, 1.2, 0.8, 1.2},
	},
	["led"] = {
		{"Spine", 0x8EDBFF, 0, 7.15, 2.7, 1.5, 3.6, 1.5},
		{"Spine", 0x55B6F4, 0, 7.15, 4.4, 1.3, 2.3, 1.3},
		{"Spine", 0x55B6F4, -2.1, 6.9, 3.1, 1.2, 2.2, 1.3},
		{"Spine", 0x55B6F4, 2.1, 6.9, 3.1, 1.2, 2.2, 1.3},
		{"Fang", 0xFFFEF3, -1.25, 1.6, -6.5, 0.65, 1.7, 0.6},
		{"Fang", 0xFFFEF3, 1.25, 1.6, -6.5, 0.65, 1.7, 0.6},
		{"Crystal", 0xD1FAFF, 0, 12.25, -2.16, 0.7, 1.1, 0.9},
		{"Wing", 0xD1FAFF, -6.8, 1.6, -2.6, 0.9, 1, 2.2},
		{"Wing", 0xD1FAFF, 6.8, 1.6, -2.6, 0.9, 1, 2.2},
	},
	["pisek"] = {
		{"Spine", 0x8D4833, 0, 7.15, 2.9, 1.6, 2, 1.6},
		{"Spine", 0xFFE29C, 0, 9.15, 3.1, 0.9, 0.9, 1},
		{"Spine", 0xAC5229, 0, 7.15, 4.7, 1.3, 1.3, 1.3},
		{"Horn", 0x7CCBDD, 0, 10.56, -1.44, 1.3, 1.6, 1.3},
		{"Horn", 0xB9EEF6, 0, 12.16, -1.44, 0.7, 0.8, 0.7},
		-- Zlaty obojek s tyrkysem
		{"Ruff", 0xF2B632, 0, 4.6, -3.2, 5.4, 0.9, 0.9},
		{"Ruff", 0x7CCBDD, 0, 3.9, -3.5, 1.2, 1.3, 0.8},
	},
}

-- Cupynka mladete na temeni: prvni nabeh zivlu, ze ktereho pozdeji vyroste hreben, rohy nebo strom.
-- Radek: barva, stred X, spodek Y nad temenem, stred Z od stredu temene, sirka, vyska, hloubka.
local cupynky: { [string]: { { number } } } = {
	ohnivy = { { 0xEA3825, 0, 0, 0, 1.7, 1.2, 1.6 }, { 0xFFB733, 0.15, 1.2, 0, 0.95, 1.1, 0.95 } },
	vodni = { { 0x46B6F1, 0, 0, 0, 1.3, 1.1, 1.6 }, { 0x89FFF1, 0, 1.1, 0.35, 0.85, 0.8, 0.9 } },
	zemni = { { 0x518E47, 0, 0, 0, 0.6, 1.2, 0.6 }, { 0x98DE57, -0.95, 1.1, 0, 1.6, 0.5, 1.1 }, { 0xA0E748, 0.95, 1.15, 0, 1.6, 0.5, 1.1 } },
	vzdusny = { { 0xFFFEF3, 0, 0, 0, 1.4, 1, 1.7 }, { 0x84CDEF, 0.2, 1, 0.4, 0.9, 0.9, 1 } },
	para = { { 0xFCD7F7, -0.2, 0, 0, 2, 0.95, 1.6 }, { 0xFFFEF3, 0.35, 0.95, 0, 1.2, 0.8, 1.1 } },
	lava = { { 0x463345, 0, 0, 0, 2, 0.8, 1.7 }, { 0xFFB733, 0, 0.8, 0, 1, 1.1, 1 } },
	blesk = { { 0xFF8A17, 0.35, 0, 0, 1, 0.95, 1.1 }, { 0xFF8A17, 0, 0.95, 0, 1.8, 0.55, 1.1 }, { 0xFFB733, -0.45, 1.5, 0, 0.9, 0.95, 1.1 } },
	priroda = { { 0x6EC13D, 0, 0, 0, 0.6, 0.8, 0.6 }, { 0xF96086, 0, 0.8, 0, 1.5, 0.9, 1.5 }, { 0xFFB733, 0, 1.7, 0, 0.7, 0.35, 0.7 } },
	led = { { 0x8EDBFF, 0, 0, 0, 0.95, 1.8, 1 }, { 0x55B6F4, -0.9, 0, 0, 0.8, 1.05, 0.9 }, { 0x55B6F4, 0.9, 0, 0, 0.8, 1.05, 0.9 } },
	pisek = { { 0xBD652D, 0, 0, 0, 1.6, 0.8, 1.6 }, { 0xFFE29C, 0.25, 0.8, 0, 0.95, 0.8, 0.95 } },
}

-- Vzor na hrbete a bocich. pruhy = pasy pres hrbet, skvrny = ctverecky na bocich a na hrbete.
-- na = dil, na kterem vzor je (jmeno a kolikaty v tabulce), u obou krunyru je trup schovany.
type Vzor = { jak: string, rgb: number, na: string }
local vzory: { [string]: Vzor } = {
	ohnivy = { jak = "pruhy", rgb = 0xC63826, na = "Body" },
	vodni = { jak = "skvrny", rgb = 0x449FED, na = "Body" },
	zemni = { jak = "skvrny", rgb = 0x3E9A62, na = "Shell" },
	vzdusny = { jak = "skvrny", rgb = 0xD9F3FF, na = "Body" },
	para = { jak = "skvrny", rgb = 0xC9A5F5, na = "Body" },
	lava = { jak = "skvrny", rgb = 0xFF8A1C, na = "Shell" },
	blesk = { jak = "pruhy", rgb = 0xFFCF43, na = "Body" },
	priroda = { jak = "skvrny", rgb = 0xB3F25A, na = "Body" },
	led = { jak = "skvrny", rgb = 0xE8FBFF, na = "Body" },
	pisek = { jak = "pruhy", rgb = 0xAC5229, na = "Body" },
}

-- Tri faze rustu (autor 24. 12.: baby malicke a roztomile, junior o dost vetsi, dospely jeste o vic).
-- 1 mlade: velka hlava a oci nizko na tvari, baculate telicko, kratke nozky, pahyly kridel, cupynka
-- 2 junior: model z tabulky a k nemu drobne detaily
-- 3 dospely: vysoke silne nohy, mohutna hrud, zvednuta mensi hlava, prisne oboci a znaky zivlu z tabulky dospeli
StudsPets.MLADE = 1
StudsPets.JUNIOR = 2
StudsPets.DOSPELY = 3
StudsPets.NEJVYSSI = 4 -- uroven 10; zatim jen druhy z VLASTNI, ostatni v ni zustanou dospele

-- Druhy, ktere maji pro kazdou fazi vlastni voxelovy model (Peti<Jmeno>.luau) misto tabulky
local VLASTNI: { [string]: (faze: number) -> PetiStavba.Dily } = {
	vzdusny = PetiZephyrl.dily,
	priroda = PetiBloomtail.dily,
	pisek = PetiDunerake.dily,
	led = PetiFrostnip.dily,
	vodni = PetiPuddlefin.dily,
	para = PetiVapurr.dily,
	zemni = PetiMossback.dily,
	lava = PetiMagmaw.dily,
	ohnivy = PetiCindrake.dily,
	blesk = PetiVoltail.dily,
}

-- JEDINE misto s velikosti mazlicku: jeden dil mrizky ve studech podle faze.
StudsPets.KROK = { 0.095, 0.16, 0.21, 0.44 } -- ve vybehu, v hnizde a v arene (vyska asi 1,4 / 2,5 / 4 / 8,5 studu; Max ma byt obr, autor 24. 12.)
StudsPets.KROK_U_HRACE = { 0.085, 0.13, 0.165, 0.3 } -- partak: dospely sahne postave pod krk a nezakryje kameru
StudsPets.KROK_V_BUDOVE = { 0.1, 0.15, 0.185, 0.24 } -- rodice na dvorku chovny a mazlicek v doju: dva dospeli se tam musi vejit
StudsPets.KROK_NA_RAMENI = { 0.07, 0.065, 0.055, 0.05 }
StudsPets.RUST_VE_FAZI = 0.03 -- uvnitr faze mazlicek roste jen mirne, skok je az mezi fazemi

-- Velikost ve vybehu. urovniVeFazi = kolik urovni uz od zacatku faze ma.
function StudsPets.krok(faze: number, urovniVeFazi: number): number
	return StudsPets.KROK[faze] * (1 + urovniVeFazi * StudsPets.RUST_VE_FAZI)
end

type Dil = { jmeno: string, rgb: number, x: number, y: number, z: number, sx: number, sy: number, sz: number }

-- Dily, ktere patri k hlave. Vsechno ostatni je telo (meni velikost s telem).
local HLAVA: { [string]: boolean } = {
	Head = true, Crown = true, Stud = true, Eye = true, Iris = true, Shine = true, Blush = true, Smile = true,
	Snout = true, Nose = true, Mark = true, Mask = true, Beak = true, Fang = true, Whisker = true,
	Brow = true, Ear = true, Crest = true, Petal = true, Pollen = true, Bolt = true, Crystal = true, Horn = true,
}
-- Ozdoby, ktere mlade jeste nema vubec
local BEZ_U_MLADETE: { [string]: boolean } = {
	Crest = true, Mark = true, Crystal = true, Flame = true, Bolt = true, Fang = true,
	Brow = true, Petal = true, Pollen = true, Ruff = true,
}
local SVITI: { [string]: boolean } = { Flame = true, Bolt = true, Glow = true }

-- Nejvic dilu modelu podle faze. Detaily se pridavaji od nejdulezitejsich a na hranici prestanou.
local NEJVIC_DILU = { 50, 65, 80 }

-- Jak faze meni postavu z tabulky. Trup se meri od sve spodni predni hrany, hlava od sveho spodku.
type Postava = {
	trup: Vector3, -- kolikrat sirsi, vyssi a delsi
	spodek: number, -- jak vysoko je bricho (jen kdo ma tlapky)
	predek: number, -- kde trup vpredu zacina
	tlapky: Vector3,
	hlava: number, -- velikost hlavy
	hlavaY: { number }, -- spodek hlavy = [1] + [2] * puvodni
	hlavaZ: { number },
}
local MALA: Postava = {
	trup = Vector3.new(0.86, 0.62, 0.68), spodek = 0.75, predek = -1.9, tlapky = Vector3.new(0.88, 0.55, 0.72),
	hlava = 1, hlavaY = { 0.7, 0.52 }, hlavaZ = { -0.62, 0.6 },
}
local VELKA: Postava = {
	trup = Vector3.new(1.2, 1.12, 1.12), spodek = 2.5, predek = -3, tlapky = Vector3.new(1.32, 1.42, 1.2),
	hlava = 0.95, hlavaY = { 0.6, 1.5 }, hlavaZ = { -1, 1 },
}

local function nacist(radky: { { string | number } }): { Dil }
	local dily: { Dil } = {}
	for _, r in radky do
		table.insert(dily, {
			jmeno = r[1] :: string, rgb = r[2] :: number,
			x = r[3] :: number, y = r[4] :: number, z = r[5] :: number,
			sx = r[6] :: number, sy = r[7] :: number, sz = r[8] :: number,
		})
	end
	return dily
end

local function prvni(dily: { Dil }, jmeno: string): Dil?
	for _, d in dily do
		if d.jmeno == jmeno then
			return d
		end
	end
	return nil
end

-- Odstin barvy: k > 0 svetlejsi, k < 0 tmavsi (0 az 1)
local function odstin(rgb: number, k: number): number
	local kam = if k > 0 then 255 else 0
	local vysledek = 0
	for _, rad in { 65536, 256, 1 } do
		local slozka = math.floor(rgb / rad) % 256
		vysledek += math.floor(slozka + (kam - slozka) * math.abs(k) + 0.5) * rad
	end
	return vysledek
end

-- Zmeni velikost dilu kolem kotvy (y dilu je jeho spodek, kotva je bod v prostoru)
local function zvetsit(d: Dil, ax: number, ay: number, az: number, fx: number, fy: number, fz: number)
	local stredY = d.y + d.sy / 2
	d.x = ax + (d.x - ax) * fx
	d.z = az + (d.z - az) * fz
	d.sx *= fx
	d.sy *= fy
	d.sz *= fz
	d.y = ay + (stredY - ay) * fy - d.sy / 2
end

-- Parova ozdoba: kazda strana roste od sveho prvniho dilu (vnitrni spodni hrana, u usi stred spodku).
-- nejvic = kolik dilu na kazde strane zustane.
local function poStranach(dily: { Dil }, jmeno: string, f: number, nejvic: number?)
	for _, strana in { -1, 1 } do
		local ax, ay, az = 0, 0, 0
		local mam = 0
		local i = 1
		while i <= #dily do
			local d = dily[i]
			if d.jmeno == jmeno and d.x * strana > 0 then
				mam += 1
				if mam == 1 then
					ax = if jmeno == "Ear" then d.x else d.x - strana * d.sx / 2
					ay, az = d.y, d.z
				elseif nejvic and mam > nejvic then
					table.remove(dily, i)
					continue
				end
				zvetsit(d, ax, ay, az, f, f, f)
			end
			i += 1
		end
	end
end

-- Ozdoba z vice dilu jako celek. kotva "koren" = spodek a predni hrana (ocas roste dozadu a nahoru),
-- "spodek" = spodek a stred prvniho dilu, "stred" = stred vysky (znak na cele).
local function celek(dily: { Dil }, jmeno: string, kotva: string, fx: number, fy: number, fz: number)
	local dole, nahore, vpredu = math.huge, -math.huge, math.huge
	local prvniZ: number? = nil
	for _, d in dily do
		if d.jmeno == jmeno then
			dole = math.min(dole, d.y)
			nahore = math.max(nahore, d.y + d.sy)
			vpredu = math.min(vpredu, d.z - d.sz / 2)
			prvniZ = prvniZ or d.z
		end
	end
	if not prvniZ then
		return
	end
	local ay = if kotva == "stred" then (dole + nahore) / 2 else dole
	local az = if kotva == "koren" then vpredu else prvniZ
	for _, d in dily do
		if d.jmeno == jmeno then
			zvetsit(d, 0, ay, az, fx, fy, fz)
		end
	end
end

-- Oko a s nim duhovka a odlesk: velikost a posun
local function oci(dily: { Dil }, fx: number, fy: number, odStredu: number, dolu: number)
	for _, oko in dily do
		if oko.jmeno == "Eye" then
			local ox, oy = oko.x, oko.y + oko.sy / 2
			for _, d in dily do
				if (d == oko or d.jmeno == "Iris" or d.jmeno == "Shine") and d.x * ox > 0 then
					zvetsit(d, ox, oy, d.z, fx, fy, 1)
					d.x += ox * (odStredu - 1)
					d.y -= dolu
				end
			end
		end
	end
end

-- Cumak s cenichem a pusou jako celek kolem stredu cumaku na tvari
local function cumak(dily: { Dil }, f: number, dopredu: number, dolu: number)
	local c = prvni(dily, "Snout")
	if not c then
		return
	end
	local stredY, tvar = c.y + c.sy / 2, c.z + c.sz / 2
	for _, d in dily do
		if d.jmeno == "Snout" or d.jmeno == "Nose" or d.jmeno == "Smile" then
			zvetsit(d, 0, stredY, tvar, f, f, dopredu)
			d.y -= dolu
		end
	end
end

local function postavit(dily: { Dil }, p: Postava)
	local trup, hlava = prvni(dily, "Body") :: Dil, prvni(dily, "Head") :: Dil
	local spodek, predek = trup.y, trup.z - trup.sz / 2
	-- Bez tlapek (Frostnip) lezi bricho na zemi; dospely se misto dlouhych nohou vztyci
	local tlapky = prvni(dily, "Paw") ~= nil
	local naVysku = if tlapky or p == MALA then p.trup.Y else p.trup.Y * 1.25
	local novySpodek = if tlapky then p.spodek else spodek * naVysku
	local hy, hz = hlava.y, hlava.z
	local posunY = p.hlavaY[1] + p.hlavaY[2] * hy - hy + (if tlapky or p == MALA then 0 else 1.7)
	local posunZ = p.hlavaZ[1] + p.hlavaZ[2] * hz - hz
	local function naTrupu(z: number): number
		return p.predek + (z - predek) * p.trup.Z
	end
	for _, d in dily do
		if HLAVA[d.jmeno] then
			zvetsit(d, 0, hy, hz, p.hlava, p.hlava, p.hlava)
			d.y += posunY
			d.z += posunZ
		elseif d.jmeno == "Paw" or d.jmeno == "Toe" then
			d.x *= p.trup.X
			if d.jmeno == "Toe" then
				d.z = naTrupu(d.z + 1.65) - 1.65 * p.tlapky.Z -- prsty drzi pred svou tlapkou
			else
				d.z = naTrupu(d.z)
			end
			d.sx *= p.tlapky.X
			d.sy *= p.tlapky.Y
			d.sz *= p.tlapky.Z
		else
			-- Siroky krunyr mladete se zuzi vic, at neprecniva pres hlavu
			local fx = p.trup.X * (if p == MALA and d.sx > 8 then 0.86 else 1)
			local stredY = novySpodek + (d.y + d.sy / 2 - spodek) * naVysku
			d.x *= fx
			d.z = naTrupu(d.z)
			d.sx *= fx
			d.sy *= naVysku
			d.sz *= p.trup.Z
			d.y = stredY - d.sy / 2
		end
	end
end

local function mlade(dily: { Dil }, id: string)
	for i = #dily, 1, -1 do
		if BEZ_U_MLADETE[dily[i].jmeno] then
			table.remove(dily, i)
		end
	end
	poStranach(dily, "Wing", 0.55, 2)
	poStranach(dily, "Claw", 0.6)
	poStranach(dily, "Leaf", 0.6)
	poStranach(dily, "Ear", 0.62)
	celek(dily, "Tail", "koren", 0.6, 0.6, 0.6)
	celek(dily, "Whisker", "stred", 0.9, 0.9, 1)
	oci(dily, 1.32, 1.3, 1.07, 0.45)
	cumak(dily, 0.74, 0.8, 0.35)
	for _, d in dily do
		if d.jmeno == "Blush" then
			d.x *= 1.07
			d.y -= 0.85
		elseif d.jmeno == "Wing" and d.y > 2 then
			d.z += 1.6 -- pahyl vykukuje za velkou hlavou
		end
	end
	postavit(dily, MALA)
	local temeno = prvni(dily, "Crown") :: Dil
	for _, c in cupynky[id] or {} do
		table.insert(dily, {
			jmeno = "Tuft", rgb = c[1], x = c[2], y = temeno.y + temeno.sy + c[3], z = temeno.z + c[4],
			sx = c[5], sy = c[6], sz = c[7],
		})
	end
end

local function dospely(dily: { Dil }, id: string)
	for _, d in nacist(dospeli[id] or {}) do
		table.insert(dily, d)
	end
	poStranach(dily, "Wing", 1.35)
	poStranach(dily, "Claw", 1.3)
	poStranach(dily, "Ruff", 1.35)
	poStranach(dily, "Ear", 1.18)
	if id ~= "zemni" then
		poStranach(dily, "Leaf", 1.45)
	end
	celek(dily, "Tail", "koren", 1.2, 1.2, 1.2)
	if id == "lava" then
		-- Ze skorapky vyrostla sopka
		for _, d in dily do
			if d.jmeno == "Shell" or d.jmeno == "Flame" then
				zvetsit(d, 0, 6.23, 2.53, 1.08, 1.2, 1.08)
			end
		end
	end
	-- Hreben a krystaly rostou hlavne do vysky, at se vejdou mezi vystupky na hlave
	celek(dily, "Crest", "spodek", 1, 1.35, 1.3)
	celek(dily, "Crystal", "spodek", 1.15, 1.6, 1)
	celek(dily, "Bolt", "spodek", 1.3, 1.35, 1.3)
	celek(dily, "Mark", "stred", 1.25, 1.25, 1)
	oci(dily, 1, 0.86, 1, 0)
	cumak(dily, 1.12, 1.45, 0)
	celek(dily, "Beak", "stred", 1.3, 1.3, 1.25)
	postavit(dily, VELKA)
	-- Mohutna hrud: vystupuje pred nohy
	local hrud = prvni(dily, "Chest") :: Dil
	hrud.sx *= 1.12
	hrud.sz = 1.5
	hrud.z -= 0.35
end

-- Drobne dily, ktere si model odvodi sam ze svych velkych dilu a barev. Poradi je podle dulezitosti:
-- na hranici NEJVIC_DILU zbytek vypadne.
local function detaily(dily: { Dil }, id: string, faze: number)
	local mladeti, dospelemu = faze == StudsPets.MLADE, faze == StudsPets.DOSPELY
	local trup, hlava = prvni(dily, "Body") :: Dil, prvni(dily, "Head") :: Dil
	local zaklad = table.clone(dily)
	local tvar = hlava.z - hlava.sz / 2 -- rovina obliceje
	local davka: { Dil } = {}
	local function pridat(jmeno: string, rgb: number, x: number, y: number, z: number, sx: number, sy: number, sz: number)
		table.insert(davka, { jmeno = jmeno, rgb = rgb, x = x, y = y, z = z, sx = sx, sy = sy, sz = sz })
	end
	-- Davka se prida cela, nebo vubec: pul paru drapku nebo jedna nozdra by vypadaly jako chyba
	local function hotovo()
		if #dily + #davka <= NEJVIC_DILU[faze] then
			table.move(davka, 1, #davka, #dily + 1, dily)
		end
		davka = {}
	end
	-- Pas kolem dilu (kouzek vystoupi na bocich i nahore): jeden kvadr misto tri plosek
	local function pas(jmeno: string, rgb: number, d: Dil, z: number, sirka: number, odspodu: number, ven: number)
		pridat(jmeno, rgb, d.x, d.y + d.sy * odspodu, z, d.sx + 2 * ven, d.sy * (1 - odspodu) + ven, sirka)
	end

	if mladeti then
		-- Baculate tvare a brisko: sirsi a nizsi kvadr pres hlavu a pres telo
		pridat("Cheek", hlava.rgb, 0, hlava.y + 0.55, hlava.z - 0.7, hlava.sx + 0.9, 2.5, hlava.sz - 2.9)
		pridat("Belly", trup.rgb, 0, trup.y + 0.45, trup.z + 0.25, trup.sx + 0.9, trup.sy * 0.62, trup.sz * 0.8)
	end
	hotovo()
	-- Druhy maly odlesk v oku
	for _, d in zaklad do
		if d.jmeno == "Eye" then
			pridat("Shine", 0xFFFEF3, d.x + d.sx * 0.24, d.y + d.sy * 0.36, d.z - 0.24, d.sx * 0.24, d.sy * 0.17, 0.14)
		end
	end
	hotovo()
	-- Oboci: mlade zadne, junior rovne, dospely prisne (vnitrni konec niz)
	local maOboci = prvni(zaklad, "Brow") ~= nil
	local barvaOboci = odstin(hlava.rgb, -0.45)
	for _, d in zaklad do
		if d.jmeno == "Eye" and not mladeti then
			local s = if d.x > 0 then 1 else -1
			local vrch = d.y + d.sy
			if dospelemu then
				if not maOboci then
					pridat("Brow", barvaOboci, d.x + s * 0.4, vrch - 0.05, tvar - 0.22, 1.5, 0.55, 0.7)
				end
				pridat("Brow", if maOboci then 0x5269C5 else barvaOboci, d.x - s * 0.5, vrch - 0.5, tvar - 0.26, 1.1, 0.55, 0.76)
			elseif not maOboci then
				pridat("Brow", barvaOboci, d.x + s * 0.1, vrch + 0.16, tvar - 0.1, 1.5, 0.34, 0.36)
			end
		end
	end
	hotovo()

	-- Vzor na hrbete a bocich
	local vzor = vzory[id]
	local plocha = prvni(zaklad, vzor.na) :: Dil
	local zada = hlava.z + hlava.sz / 2 -- za hlavou je hrbet videt
	local konec = plocha.z + plocha.sz / 2
	local volno = konec - math.max(zada, plocha.z - plocha.sz / 2)
	local jmenoVzoru = if id == "lava" and dospelemu then "Glow" else "Stripe"
	if vzor.jak == "pruhy" then
		local kolik = if mladeti then 2 else 3
		for i = 1, kolik do
			local z = konec - volno * (i - 0.5) / kolik
			pas(jmenoVzoru, vzor.rgb, plocha, z, volno / kolik * 0.52, 0.3 + 0.12 * (i % 2), 0.14)
		end
	else
		local v = if mladeti then 0.85 elseif dospelemu then 1.5 else 1.15
		for _, s in { -1, 1 } do
			local x = s * (plocha.x + plocha.sx / 2)
			pridat(jmenoVzoru, vzor.rgb, x, plocha.y + plocha.sy * 0.52, konec - volno * 0.3, 0.3, v, v)
			pridat(jmenoVzoru, odstin(vzor.rgb, -0.12), x, plocha.y + plocha.sy * 0.22, konec - volno * 0.3 - v * 1.25, 0.26, v * 0.75, v * 0.75)
		end
		if vzor.na == "Body" then
			local vrch = plocha.y + plocha.sy
			pridat(jmenoVzoru, vzor.rgb, plocha.sx * 0.24, vrch - 0.1, konec - volno * 0.35, v, 0.24, v)
			pridat(jmenoVzoru, odstin(vzor.rgb, -0.12), -plocha.sx * 0.22, vrch - 0.1, konec - volno * 0.68, v * 0.8, 0.22, v * 0.8)
		else
			-- Krunyr je videt i zezadu
			pridat(jmenoVzoru, vzor.rgb, -plocha.sx * 0.2, plocha.y + plocha.sy * 0.4, konec, v, v, 0.3)
			pridat(jmenoVzoru, odstin(vzor.rgb, -0.12), plocha.sx * 0.24, plocha.y + plocha.sy * 0.2, konec, v * 0.8, v * 0.8, 0.26)
		end
	end
	hotovo()

	-- Drapky na prednich tlapkach
	if not mladeti then
		local kolik = if dospelemu then 3 else 2
		for _, d in zaklad do
			if d.jmeno == "Toe" then
				for i = 1, kolik do
					local x = d.x + (i - (kolik + 1) / 2) * d.sx / kolik
					pridat("Toe", 0xFFF6DC, x, 0.06, d.z - d.sz / 2 - 0.08, d.sx / kolik * 0.5, d.sy * 0.5, 0.5)
				end
			end
		end
	end
	hotovo()

	-- Ocas: tmavy krouzek a svetla spicka
	local ocasy: { Dil } = {}
	for _, d in zaklad do
		if d.jmeno == "Tail" then
			table.insert(ocasy, d)
		end
	end
	for i, d in ocasy do
		if i == 1 or (dospelemu and i <= 3) then
			pas("Tail", odstin(d.rgb, if i % 2 == 1 then -0.22 else 0.28), d, d.z + d.sz * 0.12, d.sz * 0.24, -0.04, 0.13)
		end
	end
	hotovo()

	-- Chlupy nebo supiny na hrudi
	local hrud = prvni(zaklad, "Chest")
	if hrud and not mladeti then
		local pred = hrud.z - hrud.sz / 2
		pridat("Chest", odstin(hrud.rgb, -0.14), 0, hrud.y + hrud.sy * 0.18, pred, hrud.sx * 0.62, hrud.sy * 0.16, 0.24)
		pridat("Chest", odstin(hrud.rgb, -0.14), 0, hrud.y + hrud.sy * 0.5, pred, hrud.sx * 0.78, hrud.sy * 0.16, 0.24)
	end

	hotovo()

	-- Hriva na tyle: hrac se na mazlicka diva hlavne zezadu
	local usi = prvni(zaklad, "Ear")
	local barvaHrivy = if usi then usi.rgb else odstin(hlava.rgb, -0.3)
	if not mladeti then
		pridat("Nape", barvaHrivy, 0, hlava.y + hlava.sy * 0.3, zada, hlava.sx * 0.26, hlava.sy * 0.66, if dospelemu then 1.1 else 0.5)
		if dospelemu then
			pridat("Nape", odstin(barvaHrivy, 0.18), 0, hlava.y + hlava.sy * 0.12, zada, hlava.sx * 0.5, hlava.sy * 0.42, 0.7)
		end
		hotovo()
		-- Licni chlupy
		for _, s in { -1, 1 } do
			local ven = if dospelemu then 0.85 else 0.4
			pridat("Cheek", odstin(hlava.rgb, 0.16), s * (hlava.sx / 2 + ven / 2 - 0.1), hlava.y + 0.7, hlava.z - 1.2, ven, hlava.sy * (if dospelemu then 0.4 else 0.28), 1.7)
		end
		hotovo()
	end

	-- Svetle ponozky nad tlapkami
	for _, d in zaklad do
		if d.jmeno == "Paw" then
			pridat("Paw", odstin(d.rgb, 0.2), d.x, d.sy * 0.4, d.z, d.sx + 0.24, d.sy * 0.17, d.sz + 0.24)
		end
	end
	hotovo()
	-- Pero nebo blana na kridlech
	for _, d in zaklad do
		if (d.jmeno == "Wing" or d.jmeno == "Claw") and d.sy > 1.5 and not mladeti then
			local s = if d.x > 0 then 1 else -1
			pridat(d.jmeno, odstin(d.rgb, if d.rgb > 0xE00000 then -0.16 else 0.2), d.x + s * d.sx * 0.3, d.y + d.sy * 0.2, d.z, d.sx * 0.5, d.sy * 0.5, d.sz + 0.26)
		end
	end
	hotovo()
	-- Nozdry u tech, kdo nemaji cumak ani zobak
	if not mladeti and not prvni(zaklad, "Snout") and not prvni(zaklad, "Beak") then
		local usta = prvni(zaklad, "Smile") :: Dil
		for _, s in { -1, 1 } do
			pridat("Nose", odstin(hlava.rgb, -0.5), s * 0.42, usta.y + 1.5, tvar, 0.34, 0.3, 0.2)
		end
		hotovo()
	end
end

-- Dve plochy ve stejne rovine by blikaly: pozdejsi dil se na te strane o kousek zvetsi
local ROVINA, ODLEPIT = 0.045, 0.08
local function rozlepit(dily: { Dil })
	type Kvadr = { od: { number }, po: { number } }
	local kvadry: { Kvadr } = {}
	for i, d in dily do
		kvadry[i] = {
			od = { d.x - d.sx / 2, d.y, d.z - d.sz / 2 },
			po = { d.x + d.sx / 2, d.y + d.sy, d.z + d.sz / 2 },
		}
	end
	local function prekryv(a: Kvadr, b: Kvadr, osa: number): boolean
		return math.min(a.po[osa], b.po[osa]) - math.max(a.od[osa], b.od[osa]) > 0.02
	end
	for _ = 1, 4 do
		local zmena = false
		for i = 2, #kvadry do
			local a = kvadry[i]
			for j = 1, i - 1 do
				local b = kvadry[j]
				for osa = 1, 3 do
					if prekryv(a, b, osa % 3 + 1) and prekryv(a, b, (osa + 1) % 3 + 1) then
						if math.abs(a.po[osa] - b.po[osa]) < ROVINA then
							a.po[osa] = b.po[osa] + ODLEPIT
							zmena = true
						end
						if math.abs(a.od[osa] - b.od[osa]) < ROVINA and not (osa == 2 and a.od[2] < 0.02) then
							a.od[osa] = b.od[osa] - ODLEPIT
							zmena = true
						end
					end
				end
			end
		end
		if not zmena then
			break
		end
	end
	for i, d in dily do
		local k = kvadry[i]
		d.x, d.y, d.z = (k.od[1] + k.po[1]) / 2, math.max(k.od[2], 0), (k.od[3] + k.po[3]) / 2
		d.sx, d.sy, d.sz = k.po[1] - k.od[1], k.po[2] - d.y, k.po[3] - k.od[3]
	end
end

local hotove: { [string]: { Dil } } = {}

local function dilyFaze(id: string, faze: number): { Dil }?
	local radky = modely[id]
	if not radky then
		return nil
	end
	local klic = id .. faze
	local ulozene = hotove[klic]
	if ulozene then
		return ulozene
	end
	local dily = nacist(radky)
	-- I pod jednim studem jsou na hlave videt skutecne vystupky.
	local temeno = prvni(dily, "Crown") :: Dil
	for _, x in { -2, 2 } do
		for _, dz in { -1.55, 1.55 } do
			table.insert(dily, { jmeno = "Stud", rgb = temeno.rgb, x = x, y = temeno.y + temeno.sy, z = temeno.z + dz, sx = 1.25, sy = 0.45, sz = 1.25 })
		end
	end
	if faze == StudsPets.MLADE then
		mlade(dily, id)
	elseif faze == StudsPets.DOSPELY then
		dospely(dily, id)
	end
	detaily(dily, id, faze)
	rozlepit(dily)
	hotove[klic] = dily
	return dily
end

-- Voxelova podoba z PetiStavba: hladke kostky, smi byt natocene
local STRANY = { "TopSurface", "BottomSurface", "LeftSurface", "RightSurface", "FrontSurface", "BackSurface" }
local vlastniDily: { [string]: PetiStavba.Dily } = {}
local function postavitVlastni(model: Model, id: string, faze: number, podlaha: CFrame, krok: number)
	local klic = id .. faze
	local dily = vlastniDily[klic]
	if not dily then
		dily = VLASTNI[id](faze)
		vlastniDily[klic] = dily
	end
	for _, d in dily do
		local p = Instance.new("Part")
		p.Name = d.jmeno
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.Size = Vector3.new(d.sx, d.sy, d.sz) * krok
		p.CFrame = podlaha * CFrame.new(d.x * krok, d.y * krok, d.z * krok)
			* CFrame.Angles(0, math.rad(d.ry), 0) * CFrame.Angles(math.rad(d.rx), 0, 0) * CFrame.Angles(0, 0, math.rad(d.rz))
		p.Color = Color3.fromRGB(math.floor(d.rgb / 65536), math.floor(d.rgb / 256) % 256, d.rgb % 256)
		p.Material = if d.sviti then Enum.Material.Neon else Enum.Material.SmoothPlastic
		for _, strana in STRANY do
			(p :: any)[strana] = Enum.SurfaceType.Smooth
		end
		-- Stin jen od velkych kusu: drobna pera ho nezmeni a stoji vykon
		p.CastShadow = not d.sviti and d.sx * d.sy * d.sz > 2
		p.Parent = model
	end
end

-- Hladke modely z Blenderu (PetiModely/<druh>.model.json, sklada je tools/peti_modely.py). Koho tam jeste
-- neni, ten zustava z kostek. Dil nese Stred a Kloub ve studech od podlahy pri velikosti Krok sve faze.
local MODELY = script.Parent:FindFirstChild("PetiModely")
local function hladkyVzor(id: string, faze: number): Instance?
	local druh = MODELY and MODELY:FindFirstChild(id)
	return druh and druh:FindFirstChild(tostring(faze))
end
local function postavitHladky(model: Model, vzor: Instance, podlaha: CFrame, krok: number)
	local mera = krok / (vzor:GetAttribute("Krok") :: number)
	for _, d in vzor:GetChildren() do
		local p = d:Clone() :: BasePart
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.Size *= mera
		p.CFrame = podlaha * CFrame.new((d:GetAttribute("Stred") :: Vector3) * mera) * CFrame.Angles(0, math.pi, 0) -- Roblox pri nahrani otoci sit celem dozadu
		p:SetAttribute("Kloub", (d:GetAttribute("Kloub") :: Vector3) * mera)
		p:SetAttribute("Stred", nil)
		p.Parent = model
	end
	model:SetAttribute("Hladky", true)
end

-- faze: 1 mlade, 2 junior, 3 dospely, 4 nejvyssi uroven (kdo ji nema, je dospely). Bez udani junior, at stare volani stavi dosavadni model.
function StudsPets.create(id: string, podlaha: CFrame, krok: number, faze: number?): Model?
	local ktera = math.clamp(math.floor(faze or StudsPets.JUNIOR), StudsPets.MLADE, if VLASTNI[id] then StudsPets.NEJVYSSI else StudsPets.DOSPELY)
	local dily = if VLASTNI[id] then {} else dilyFaze(id, ktera)
	if not dily then return nil end
	local model = Instance.new("Model")
	model.Name = id
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	model:SetAttribute("Druh", id)
	model:SetAttribute("Krok", krok)
	model:SetAttribute("Faze", ktera)
	local vzor = hladkyVzor(id, ktera)
	if vzor then
		postavitHladky(model, vzor, podlaha, krok)
	elseif VLASTNI[id] then
		postavitVlastni(model, id, ktera, podlaha, krok)
	end
	for _, d in dily do
		local barva = Color3.fromRGB(math.floor(d.rgb / 65536), math.floor(d.rgb / 256) % 256, d.rgb % 256)
		local kde = podlaha * CFrame.new(d.x * krok, (d.y + d.sy / 2) * krok, d.z * krok)
		local p = Studs.dil(model, d.jmeno, kde, Vector3.new(d.sx, d.sy, d.sz) * krok, barva)
		local drobny = math.min(d.sx, d.sy, d.sz) < 1
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.CastShadow = not drobny
		if drobny then Studs.povrch(p, true) end
		if ktera == StudsPets.DOSPELY and SVITI[d.jmeno] then p.Material = Enum.Material.Neon end
	end
	model.WorldPivot = podlaha
	return model
end

return StudsPets
