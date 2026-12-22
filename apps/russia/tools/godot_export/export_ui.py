#!/usr/bin/env python3
"""Interface strings of the Godot game from the app's ARB files (ru/en/kk):
python3 tools/godot_export/export_ui.py  ->  game_godot/data/ui.json
Placeholders {name} are kept; Godot substitutes them in ui.gd."""
import json
import shutil
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
KEYS = [
    "appName",
    'violatorClassificationTitle', 'violatorRedLight', 'violatorPedestrianYield', 'violatorSolidLine', 'violatorWrongLaneTurn', 'violatorPrioritySign', 'violatorArrowYield', 'violatorWaffleBlock', 'violatorEmergencyYield', 'violatorNoLights', 'violatorWeatherSpeed',
    "crossroadsNobodyMoves", "crossroadsReasonOfficer", "crossroadsArticleOfficer", "crossroadsReasonCanGo",
    "achievementAwardTitle", "achievementAwardPosition",
    "close", "share", "gameLeaderboard", "gameRatingLoading", "gameRatingReload", "gameRatingPendingRun", "gameRatingEmpty", "gameRatingUnavailable", "gameRatingStaleAt", "gameRatingYou",
    "gameRunsGetPremium", "gameResultRanking", "gameRunMistakesButton", "gameDistance", "gameMistakesReview",
    "gameShareText", "gameShareScore", "gameShareDetails", "gameShareDetailsCity", "gameShareDetailsScoreOnly",
    "gameCityTitle", "gamesCrossroadsTitle", "gamesParkingTitle", "gamesViolatorTitle",
    'reportQuestionTooltip', 'reportQuestionBody', 'reportQuestionHint',
    'reportSend', 'reportSending', 'reportSent', 'reportFailed', 'cancel',
    'gameDebugPerfMemoryFootprint', 'gameDebugTier', 'gameDebugPerfObjects', 'gameDebugPerfRetained',
    'gameDebugMenuTitle', 'gameDebugRewardCar', 'gameDebugRewardPaint', 'gameDebugRewardQueue', 'gameDebugRewardHint',
    'gameDebugPerfShow', 'gameDebugPerfHide',
    'gameCarSedan', 'gamePaintBlue',
    'gameExitToMenu', 'soundEffects', 'gameSeconds', 'gameContinue', 'gameFinishRide', 'gameCorrect', 'gameMistake', 'gameTimeUp', 'gameCorrectAnswer',
    'gameGarage', 'gamesGarageLocked', 'gameLobbyRecord', 'gameLobbyColour', 'gameLobbyNewRun', 'gameRunsTitle',
    'gameAchievementsTitle', 'gameAchievementsHint', 'gameAchievementProgress',
    'gameUnlockCar', 'gameUnlockPaint',
    'gameAchievementsComplete', 'gamePaintAllCars',
    'gameAchievementCount', 'gameSoundOn', 'gameSoundOff',
    'gameVoiceOn', 'gameVoiceOff', 'gameVoiceUnavailable',
    'voicePremium', 'voiceSpeed', 'voiceSpeedHint', 'voiceSpeedValue', 'voicePremiumRequired', 'voicePlaybackUnavailable', 'ttsAnswerOptions', 'ttsAnswer',
    'gameSpeedUnit', 'gameMeters', 'gameKilometers', 'gameViolations', 'gamePause', 'gamePauseSound', 'gamePauseVoice', 'gameRunProgress',
    'gameSpeedLimitLabel', 'gameOncoming', 'gameOneWayAgainst', 'gameRoadworksHit', 'gameCollision',
    'gameOffroad', 'gamePriorityViolation', 'gameSpeeding', 'gameOvertakingProhibited', 'gamePedestrianYield',
    'gameRailwayViolation', 'gameStopViolation', 'gameRedLightViolation', 'gameWrongManeuver', 'gameIllegalManeuver', 'gameLeft',
    'gameRight', 'gameGas', 'gameOver', 'gameCorrectAnswers', 'gameAnswersOf', 'gameNoViolations', 'gameScore', 'gameBrake', 'gameGasHint', 'gameResolving', 'gameExit', 'gameLobbyContinue',
    'ticket', 'gameTipGas', 'gameTipSteer', 'gameTipTurn', 'gameTipNext', 'gameTipDone',
    'gameTrafficControllerTitle', 'gameTrafficSignalQuestion', 'gameTrafficHintButton',
    'gameTrafficHintArmUp', 'gameTrafficHintForwardFront', 'gameTrafficHintForwardRight',
    'gameTrafficHintForwardLeft', 'gameTrafficHintWall', 'gameTrafficHintSide',
    'gameTrafficHintBack', 'gameTrafficHintTramLeft', 'gameTrafficHintTramStraight',
    'gameActionStraight', 'gameActionRight', 'gameActionLeft', 'gameActionUTurn', 'gameActionStand',
    'gameRestart', 'gameBestScoreLabel', 'gameNewRecord', 'gameSolvedLabel', 'gameAccuracyLabel', 'gameComboLabel',
    'gameBestScore', 'gameCurrentCombo', 'gameSecondsLeft', 'gameOverTitle',
    'gameCrossroadsPriorityTitle', 'gameCrossroadsPromptWhoGoesFirst', 'gameCrossroadsPromptWhoGoesNext',
    'gameCrossroadsStepOf', 'gameCrossroadsCollision', 'gameCrossroadsShouldGo',
    'gameCrossroadsHowTo', 'gameCrossroadsTapHint', 'gameCrossroadsResetCamera',
    'gameCrossroadsNextCrossroad', 'gameCrossroadsRepeatCrossroad',
    'continueButton', 'crossroadsReasonRedLight', 'crossroadsArticleRedLight',
    'gameCrossroadsCatAll', 'gameCrossroadsCatSigns', 'gameCrossroadsCatTrafficLights', 'gameCrossroadsCatHard',
    'gameCrossroadsCatRoundabout', 'gameCrossroadsCatRegulator', 'gameCrossroadsCatBicycles',
    'gameCrossroadsModeBlitz', 'gameCrossroadsModePractice', 'gameCrossroadsTopics', 'gameCrossroadsSolved', 'gameCrossroadsTryAgain',
    'gameCrossroadsModeArcade', 'gameCrossroadsModeTraining',
    'crossroadsHardSituationBadge', 'crossroadsHardBonusBadge', 'crossroadsTimeBonus10s', 'crossroadsPedestrian',
    'crossroadsReasonPedestrianViolation', 'crossroadsArticlePedestrian', 'crossroadsReasonEarlyExit', 'crossroadsArticleEarlyExit', 'gameCrossroadsCrash', 'gameAnswerWrong',
    'gameCrossroadsSolvedCount', 'gameCrossroadsExplanationTitle', 'gameCrossroadsCompleteTitle',
    'gameParkingTouch', 'gameParkingParked', 'gameParkingFindSpot', 'gameParkingBusStop', 'gameParkingNoStopping', 'gameParkingJunction',
    'gameViolatorSelectTitle', 'gameViolatorModeBlitz', 'gameViolatorModePatrol',
    'gamePedestrianYieldViolation', 'gameSolidLineViolation',
    'gameWrongLaneTurnViolation', 'gamePrioritySignViolation',
    'gameArrowYieldViolation', 'gameWaffleBlockViolation', 'gameEmergencyYieldViolation',
    'gameNoLightsViolation', 'gameWeatherSpeedViolation', 'gameViolatorLifeRestored',
    'gameViolatorPhaseDusk', 'gameViolatorPhaseNight', 'gameViolatorPhaseRain',
    'gameViolatorEmergencyExempt', 'gameViolatorMissedLifeWarning',
    'gameViolatorCaught',
    'gameViolatorFalseAlarm', 'gameViolatorWrongQualification', 'gameViolatorMissed',
    'gameViolatorTapHint', 'gameViolatorsCaughtStat',
]
# «Парковка»: tasks, signage and rule explanations.
KEYS += ["gameParking" + name for name in (
    "SearchMission", "MissionHotel", "MissionBayForward", "MissionAngle",
    "MissionFuel", "MissionWash", "MissionBayReverse", "MissionParallel", "MissionParallelLeft",
    "MissionGarage", "MissionGate", "MissionBackAngle", "MissionCamp", "MissionThreePoint",
    "MissionDriveway", "MissionTwoStep", "MissionColumns", "MissionPassage", "MissionExam",
    "MissionExit", "MissionYard", "Disabled", "Crosswalk", "Driveway", "SignHotel",
    "SignSchool", "SignMarket", "SignFuel", "SignShop", "SignWash", "SignOffice", "SignStation",
    "SignCafe", "SignExam", "SignExit", "SignMall", "SignSchoolBuilding",
    "Level", "Next", "Levels",
)]
# Drive HUD, garage, missions and results. Use the same keys for all languages.
KEYS += ["gamesDriveTitle", "gameLobbyStart", "gameLobbyNewRunConfirm", "settings"]
drive_source = json.loads((ROOT / "lib/l10n/app_ru.arb").read_text(encoding="utf-8"))
KEYS += [k for k in drive_source if k.startswith("drive") and k[5:6].isupper()]
out = {}
for lang in ('ru', 'en', 'kk'):
    arb = json.loads((ROOT / f'lib/l10n/app_{lang}.arb').read_text(encoding='utf-8'))
    out[lang] = {k: arb[k] for k in KEYS if k in arb}
    missing = [k for k in KEYS if k not in arb]
    if missing:
        print(lang, 'missing', missing)
(ROOT / 'game_godot/data/ui.json').write_text(json.dumps(out, ensure_ascii=False, indent=1) + '\n', encoding='utf-8')
print('ok', {k: len(v) for k, v in out.items()})

# Badge artwork is not copied: Flutter passes the few images a run can award
# (`art` in --achievement-awards), so the game build carries no second set.
stale = ROOT / 'game_godot/icons/achievements'
if stale.is_dir():
    shutil.rmtree(stale)

flame = ROOT / 'assets/images/fire.svg'
if flame.is_file():
    (ROOT / 'game_godot/icons').mkdir(parents=True, exist_ok=True)
    (ROOT / 'game_godot/icons/streak_flame.svg').write_text(flame.read_text().replace('<svg ', '<svg fill="#FFFFFF" ', 1))
