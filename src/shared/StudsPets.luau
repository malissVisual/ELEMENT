--!strict
-- Mazlicci z plastovych kostek. Mrizka v mistnich souradnicich, celo k -Z.
-- Radek: nazev dilu, barva RGB, stred X, spodek Y, stred Z, sirka, vyska, hloubka.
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

-- Dily, ktere ma navic jen dospely (faze 3): rohy, hrbetni hreben, druhy ocas, kvet. Stejna mrizka jako
-- modely. Jmeno urcuje, s cim se dil hybe (client/PohybMazlicka): Horn, Crest, Petal a Fang s hlavou,
-- Tail s ocasem, Spine, Shell, Leaf a Flame stoji s telem.
local dospeli: { [string]: { { string | number } } } = {
	["ohnivy"] = {
		{"Horn", 0xFFF1CF, -2.2, 11.07, -1.44, 0.9, 1.9, 0.9},
		{"Horn", 0xFFFEF3, -2.2, 12.97, -1.2, 0.6, 1.1, 0.6},
		{"Horn", 0xFFF1CF, 2.2, 11.07, -1.44, 0.9, 1.9, 0.9},
		{"Horn", 0xFFFEF3, 2.2, 12.97, -1.2, 0.6, 1.1, 0.6},
		{"Spine", 0xEA3825, 0, 7.15, 3.1, 1, 1.3, 1.2},
		{"Spine", 0xFF7131, 0, 7.15, 4.7, 1, 0.9, 1},
		{"Tail", 0xFFE066, 0, 7.88, 9.5, 1, 1.2, 1},
	},
	["vodni"] = {
		{"Spine", 0x377BCD, 0, 7.15, 3.4, 0.9, 2.2, 2.4},
		{"Spine", 0x58ECD5, 0, 9.35, 3.9, 0.7, 1.1, 1.3},
		{"Crest", 0x58ECD5, 0, 11.07, -1.3, 1, 1.5, 2.4},
	},
	["zemni"] = {
		{"Horn", 0x518E47, 0, 9.01, -3.74, 1.6, 1.1, 1.6},
		{"Horn", 0x98DE57, 0, 10.11, -3.74, 0.9, 0.7, 0.9},
		{"Leaf", 0xFF85A0, 0, 10.25, 5.1, 1.5, 1, 1.5},
		{"Leaf", 0xFFE066, 0, 11.25, 5.1, 0.8, 0.5, 0.8},
		{"Shell", 0x98DE57, 0, 7.2, 6.75, 3.1, 1.97, 1.85},
	},
	["vzdusny"] = {
		{"Tail", 0x729ADF, 0, 3.2, 6.2, 3.2, 1.2, 2.6},
		{"Tail", 0xFFFEF3, -1.5, 3.5, 8.3, 1.2, 0.9, 2.2},
		{"Tail", 0xFFFEF3, 1.5, 3.5, 8.3, 1.2, 0.9, 2.2},
		{"Tail", 0x5269C5, 0, 3.7, 8.7, 1.2, 0.9, 2.6},
		{"Crest", 0x84CDEF, 0, 12.19, -0.4, 1.4, 1.2, 2},
	},
	["para"] = {
		{"Tail", 0x895DD2, 2.15, 2.44, 6.21, 3.1, 2.82, 3.31},
		{"Tail", 0xAE8FE9, 4.34, 3.53, 7.1, 2.37, 4.4, 2.29},
		{"Tail", 0xF4CCF5, 4.43, 7.3, 7.06, 3.43, 2.8, 3.17},
		{"Tail", 0xFFFEF3, 4.95, 10.1, 7.06, 2.38, 1.23, 2.2},
	},
	["lava"] = {
		{"Shell", 0x463345, -5, 6.4, 2.53, 1.2, 1.2, 1.8},
		{"Shell", 0xFF5E13, -5.8, 6.7, 2.53, 0.7, 0.7, 1},
		{"Shell", 0x463345, 5, 6.4, 2.53, 1.2, 1.2, 1.8},
		{"Shell", 0xFF5E13, 5.8, 6.7, 2.53, 0.7, 0.7, 1},
		{"Flame", 0xFFE066, -0.6, 12.65, 2.4, 0.9, 1, 0.9},
	},
	["blesk"] = {
		{"Tail", 0x433378, 0, 2.6, 6.2, 1.6, 1.6, 1.8},
		{"Tail", 0xFFCF43, 0.8, 3.6, 7.6, 1.5, 1.5, 1.6},
		{"Tail", 0xFFCF43, -0.4, 4.9, 8.5, 1.8, 1.2, 1.4},
		{"Tail", 0xFFEB5A, -1.2, 5.9, 8.9, 1.3, 1.9, 1.2},
	},
	["priroda"] = {
		{"Petal", 0xFFD34D, -2.08, 9.5, -5.19, 1.42, 1.39, 0.83},
		{"Petal", 0xFFE88A, -3.23, 8.35, -5.15, 1.48, 1.41, 0.84},
		{"Petal", 0xFFD34D, -4.38, 9.5, -5.19, 1.42, 1.39, 0.83},
		{"Petal", 0xFFE88A, -3.23, 10.65, -5.15, 1.48, 1.41, 0.84},
		{"Pollen", 0xF96086, -3.23, 9.5, -5.5, 1.33, 1.48, 0.8},
		{"Tail", 0xF96086, 0, 6.4, 5.9, 2.6, 2.2, 1},
		{"Tail", 0xFFB733, 0, 7, 6.5, 1.1, 1, 0.4},
	},
	["led"] = {
		{"Spine", 0x8EDBFF, 0, 7.15, 2.7, 1.2, 2.2, 1.4},
		{"Spine", 0x55B6F4, 0, 7.15, 4.3, 1, 1.4, 1.2},
		{"Fang", 0xFFFEF3, -1.2, 2.3, -6.5, 0.5, 1, 0.5},
		{"Fang", 0xFFFEF3, 1.2, 2.3, -6.5, 0.5, 1, 0.5},
	},
	["pisek"] = {
		{"Spine", 0x8D4833, 0, 7.15, 3, 1, 1.5, 1.4},
		{"Spine", 0xAC5229, 0, 7.15, 4.6, 1, 1, 1.2},
		{"Horn", 0x7CCBDD, 0, 10.56, -1.44, 1.1, 1.2, 1.1},
	},
}

-- Tri faze rustu (zadani autora 20. 12.): 1 mlade, 2 junior (model z tabulky beze zmeny), 3 dospely.
-- Mlade ma mensi telo pod stejne velkou hlavou, vetsi oci, kratsi usi a ocas a z ozdob jen pahyly.
-- Dospely ma vetsi telo, kridla, hreben a znak zivlu a k tomu dily z tabulky dospeli.
-- Celkovou velikost (krok) urcuje ten, kdo model stavi.
StudsPets.MLADE = 1
StudsPets.JUNIOR = 2
StudsPets.DOSPELY = 3

type Dil = { jmeno: string, rgb: number, x: number, y: number, z: number, sx: number, sy: number, sz: number }

-- Dily, ktere patri k hlave. Vsechno ostatni je telo (meni velikost s telem).
local HLAVA: { [string]: boolean } = {
	Head = true, Crown = true, Eye = true, Iris = true, Shine = true, Blush = true, Smile = true,
	Snout = true, Nose = true, Mark = true, Mask = true, Beak = true, Fang = true, Whisker = true,
	Brow = true, Ear = true, Crest = true, Petal = true, Pollen = true, Bolt = true, Crystal = true, Horn = true,
}
-- Ozdoby, ktere mlade jeste nema vubec
local BEZ_U_MLADETE: { [string]: boolean } = {
	Crest = true, Mark = true, Crystal = true, Flame = true, Bolt = true, Fang = true,
	Brow = true, Petal = true, Pollen = true, Ruff = true,
}
-- Parove ozdoby: mlade z nich ma na kazde strane jen zmenseny prvni dil (pahyl)
local PAHYLY = { "Wing", "Claw", "Leaf" }
local TELO_MLADETE = 0.8
local TELO_DOSPELEHO = 1.08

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
-- jenPrvni = ostatni dily strany zmizi.
local function poStranach(dily: { Dil }, jmeno: string, f: number, jenPrvni: boolean)
	for _, strana in { -1, 1 } do
		local ax, ay, az = 0, 0, 0
		local mam = false
		local i = 1
		while i <= #dily do
			local d = dily[i]
			if d.jmeno == jmeno and d.x * strana > 0 then
				if not mam then
					mam = true
					ax = if jmeno == "Ear" then d.x else d.x - strana * d.sx / 2
					ay, az = d.y, d.z
				elseif jenPrvni then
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

-- Telo zmeni velikost kolem bodu na zemi pod hlavou, hlava se posune za nim.
local function telo(dily: { Dil }, f: number)
	local hlavaY, hlavaZ = 0, 0
	for _, d in dily do
		if d.jmeno == "Head" then
			hlavaY, hlavaZ = d.y, d.z
			break
		end
	end
	for _, d in dily do
		if HLAVA[d.jmeno] then
			d.y += hlavaY * (f - 1)
		else
			zvetsit(d, 0, 0, hlavaZ, f, f, f)
		end
	end
end

local function mlade(dily: { Dil })
	for i = #dily, 1, -1 do
		if BEZ_U_MLADETE[dily[i].jmeno] then
			table.remove(dily, i)
		end
	end
	for _, jmeno in PAHYLY do
		poStranach(dily, jmeno, 0.65, true)
	end
	poStranach(dily, "Ear", 0.7, false)
	celek(dily, "Tail", "koren", 0.7, 0.7, 0.7)
	-- Vetsi oci: duhovka a odlesk se drzi sveho oka
	for _, oko in dily do
		if oko.jmeno == "Eye" then
			local ox, oy = oko.x, oko.y + oko.sy / 2
			for _, d in dily do
				if (d.jmeno == "Eye" or d.jmeno == "Iris" or d.jmeno == "Shine") and d.x * ox > 0 and (d == oko or d.jmeno ~= "Eye") then
					zvetsit(d, ox, oy, d.z, 1.2, 1.2, 1)
				end
			end
		end
	end
	telo(dily, TELO_MLADETE)
end

local function dospely(dily: { Dil }, id: string)
	for _, d in nacist(dospeli[id] or {}) do
		table.insert(dily, d)
	end
	poStranach(dily, "Wing", 1.2, false)
	poStranach(dily, "Claw", 1.2, false)
	poStranach(dily, "Leaf", 1.25, false)
	poStranach(dily, "Ruff", 1.25, false)
	poStranach(dily, "Ear", 1.1, false)
	celek(dily, "Tail", "koren", 1.15, 1.15, 1.15)
	-- Hreben a krystaly rostou hlavne do vysky, at se vejdou mezi vystupky na hlave
	celek(dily, "Crest", "spodek", 1, 1.35, 1.3)
	celek(dily, "Crystal", "spodek", 1.15, 1.4, 1)
	celek(dily, "Bolt", "spodek", 1.3, 1.3, 1.3)
	celek(dily, "Flame", "spodek", 1.2, 1.3, 1.2)
	celek(dily, "Mark", "stred", 1.25, 1.25, 1)
	telo(dily, TELO_DOSPELEHO)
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
	if faze == StudsPets.MLADE then
		mlade(dily)
	elseif faze == StudsPets.DOSPELY then
		dospely(dily, id)
	end
	hotove[klic] = dily
	return dily
end

-- faze: 1 mlade, 2 junior, 3 dospely. Bez udani junior, at stare volani stavi dosavadni model.
function StudsPets.create(id: string, podlaha: CFrame, krok: number, faze: number?): Model?
	local ktera = math.clamp(math.floor(faze or StudsPets.JUNIOR), StudsPets.MLADE, StudsPets.DOSPELY)
	local dily = dilyFaze(id, ktera)
	if not dily then return nil end
	local model = Instance.new("Model")
	model.Name = id
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	model:SetAttribute("Druh", id)
	model:SetAttribute("Krok", krok)
	model:SetAttribute("Faze", ktera)
	local function kostka(jmeno: string, barva: Color3, x: number, y: number, z: number, sx: number, sy: number, sz: number)
		local kde = podlaha * CFrame.new(x * krok, (y + sy / 2) * krok, z * krok)
		local p = Studs.dil(model, jmeno, kde, Vector3.new(sx, sy, sz) * krok, barva)
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.CastShadow = math.min(sx, sy, sz) >= 1
		if math.min(sx, sy, sz) < 1 then Studs.povrch(p, true) end
	end
	for _, d in dily do
		local barva = Color3.fromRGB(math.floor(d.rgb / 65536), math.floor(d.rgb / 256) % 256, d.rgb % 256)
		kostka(d.jmeno, barva, d.x, d.y, d.z, d.sx, d.sy, d.sz)
		-- I pod jednim studem jsou na hlave videt skutecne vystupky.
		if d.jmeno == "Crown" then
			for _, x in { -2, 2 } do
				for _, dz in { -1.55, 1.55 } do
					kostka("Stud", barva, d.x + x, d.y + d.sy, d.z + dz, 1.25, 0.45, 1.25)
				end
			end
		end
	end
	model.WorldPivot = podlaha
	return model
end

return StudsPets
