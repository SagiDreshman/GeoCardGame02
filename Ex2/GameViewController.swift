//
//  GameViewController.swift
//  Ex2
//

import UIKit
import AVFoundation

class GameViewController: UIViewController {

    // Passed from menu
    var playerName: String = "Player"
    var playerSide: PlayerSide = .west

    // Score labels
    @IBOutlet weak var leftNameLabel: UILabel!
    @IBOutlet weak var leftScoreLabel: UILabel!
    @IBOutlet weak var rightNameLabel: UILabel!
    @IBOutlet weak var rightScoreLabel: UILabel!

    // Card image views
    @IBOutlet weak var leftCardImageView: UIImageView!
    @IBOutlet weak var rightCardImageView: UIImageView!

    // Timer
    @IBOutlet weak var timerLabel: UILabel!

    // Game state
    private var leftScore = 0      // West side
    private var rightScore = 0     // East side
    private var roundsPlayed = 0
    private let totalRounds = 10

    private var timer: Timer?
    private var remainingSeconds = 5
    // Saved between background/foreground so we can resume the same countdown phase.
    private var currentOnFinish: (() -> Void)?

    private let suits = ["hearts", "diamonds", "clubs", "spades"]
    private var leftRank = 0
    private var leftSuit = ""
    private var rightRank = 0
    private var rightSuit = ""

    // MARK: - Audio
    private var bgMusicPlayer: AVAudioPlayer?
    private var flipSoundPlayer: AVAudioPlayer?
    private var winSoundPlayer: AVAudioPlayer?
    private var gameOverSoundPlayer: AVAudioPlayer?

    // Lock the game screen to landscape only (per the spec mockups),
    // even though the menu supports both orientations.
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { .landscape }
    override var preferredInterfaceOrientationForPresentation: UIInterfaceOrientation { .landscapeRight }

    override func viewDidLoad() {
        super.viewDidLoad()
        configureUI()
        setupAudio()
        registerLifecycleObservers()
        startBackgroundMusic()
        startNewRound()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        // Leaving the screen (e.g. moving to summary). Stop everything.
        invalidateTimer()
        bgMusicPlayer?.stop()
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    // MARK: - Lifecycle observers

    /// Register for app-level background/foreground events so the timer and
    /// the background music pause when the user leaves the app and resume
    /// when they return.
    private func registerLifecycleObservers() {
        let nc = NotificationCenter.default
        nc.addObserver(self,
                       selector: #selector(appWillResignActive),
                       name: UIApplication.willResignActiveNotification,
                       object: nil)
        nc.addObserver(self,
                       selector: #selector(appDidBecomeActive),
                       name: UIApplication.didBecomeActiveNotification,
                       object: nil)
    }

    /// App is moving to background: pause both the countdown timer and the music.
    @objc private func appWillResignActive() {
        timer?.invalidate()
        timer = nil
        bgMusicPlayer?.pause()
    }

    /// App came back to the foreground: resume the timer (from remainingSeconds)
    /// and resume the background music from the same position.
    @objc private func appDidBecomeActive() {
        if timer == nil, let onFinish = currentOnFinish, remainingSeconds > 0 {
            scheduleTimer(onFinish: onFinish)
        }
        bgMusicPlayer?.play()
    }

    // MARK: - Setup

    private func configureUI() {
        switch playerSide {
        case .west:
            leftNameLabel.text = playerName
            rightNameLabel.text = "PC"
        case .east:
            leftNameLabel.text = "PC"
            rightNameLabel.text = playerName
        }
        leftScoreLabel.text = "0"
        rightScoreLabel.text = "0"
        leftCardImageView.contentMode = .scaleAspectFit
        rightCardImageView.contentMode = .scaleAspectFit
        showCardsFaceDown()
    }

    // MARK: - Audio setup

    /// Pre-load the three audio players. The files are expected to live in the
    /// app bundle (Assets/resources). Missing files are tolerated silently.
    private func setupAudio() {
        bgMusicPlayer = makePlayer(named: "bg_music", ext: "mp3", loops: true, volume: 0.4)
        flipSoundPlayer = makePlayer(named: "card_flip", ext: "mp3", loops: false, volume: 1.0)
        winSoundPlayer = makePlayer(named: "win", ext: "mp3", loops: false, volume: 1.0)
        gameOverSoundPlayer = makePlayer(named: "game_over", ext: "mp3", loops: false, volume: 1.0)
    }

    /// Create an AVAudioPlayer for a given resource. Returns nil if the file
    /// is not in the bundle, so the rest of the game keeps working.
    private func makePlayer(named name: String, ext: String, loops: Bool, volume: Float) -> AVAudioPlayer? {
        guard let url = Bundle.main.url(forResource: name, withExtension: ext) else {
            print("Audio file not found in bundle: \(name).\(ext)")
            return nil
        }
        do {
            let p = try AVAudioPlayer(contentsOf: url)
            p.numberOfLoops = loops ? -1 : 0
            p.volume = volume
            p.prepareToPlay()
            return p
        } catch {
            print("Failed to load \(name).\(ext): \(error)")
            return nil
        }
    }

    private func startBackgroundMusic() {
        bgMusicPlayer?.play()
    }

    private func playFlipSound() {
        flipSoundPlayer?.currentTime = 0
        flipSoundPlayer?.play()
    }

    /// Plays the victory sound (used when the player wins).
    private func playWinSound() {
        winSoundPlayer?.currentTime = 0
        winSoundPlayer?.play()
    }

    /// Plays the game-over sound (used when the PC wins or it's a tie).
    private func playGameOverSound() {
        gameOverSoundPlayer?.currentTime = 0
        gameOverSoundPlayer?.play()
    }

    // MARK: - Round flow

    /// Starts a new round: deal two random cards face down, wait 5 seconds,
    /// then flip them face up.
    private func startNewRound() {
        if roundsPlayed >= totalRounds {
            endGame()
            return
        }
        leftRank = Int.random(in: 1...13)
        leftSuit = suits.randomElement()!
        rightRank = Int.random(in: 1...13)
        rightSuit = suits.randomElement()!
        showCardsFaceDown()
        startCountdown(seconds: 5) { [weak self] in
            self?.flipCardsFaceUp()
        }
    }

    /// Flips the cards face up, awards a point, and waits 3 seconds before the
    /// next round (or ends the game after 10 rounds).
    private func flipCardsFaceUp() {
        showCardsFaceUp()
        scoreRound()
        startCountdown(seconds: 3) { [weak self] in
            self?.roundsPlayed += 1
            self?.startNewRound()
        }
    }

    /// Equal ranks are ignored (per the spec).
    private func scoreRound() {
        if leftRank == rightRank { return }
        if leftRank > rightRank {
            leftScore += 1
            leftScoreLabel.text = "\(leftScore)"
        } else {
            rightScore += 1
            rightScoreLabel.text = "\(rightScore)"
        }
    }

    // MARK: - Countdown

    private func startCountdown(seconds: Int, onFinish: @escaping () -> Void) {
        invalidateTimer()
        remainingSeconds = seconds
        timerLabel.text = "\(remainingSeconds)"
        currentOnFinish = onFinish
        scheduleTimer(onFinish: onFinish)
    }

    private func scheduleTimer(onFinish: @escaping () -> Void) {
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] t in
            guard let self = self else { t.invalidate(); return }
            self.remainingSeconds -= 1
            if self.remainingSeconds <= 0 {
                t.invalidate()
                self.timer = nil
                self.currentOnFinish = nil
                onFinish()
            } else {
                self.timerLabel.text = "\(self.remainingSeconds)"
            }
        }
    }

    private func invalidateTimer() {
        timer?.invalidate()
        timer = nil
        currentOnFinish = nil
    }

    // MARK: - Card display

    private func showCardsFaceDown() {
        let back = UIImage(named: "card_back")
        leftCardImageView.image = back
        rightCardImageView.image = back
        playFlipSound()
    }

    private func showCardsFaceUp() {
        leftCardImageView.image = UIImage(named: imageName(rank: leftRank, suit: leftSuit))
        rightCardImageView.image = UIImage(named: imageName(rank: rightRank, suit: rightSuit))
        playFlipSound()
    }

    /// Build the asset name for a card, e.g. (13, "clubs") -> "card_clubs_K".
    private func imageName(rank: Int, suit: String) -> String {
        let rankPart: String
        switch rank {
        case 1:  rankPart = "A"
        case 11: rankPart = "J"
        case 12: rankPart = "Q"
        case 13: rankPart = "K"
        default: rankPart = String(format: "%02d", rank)
        }
        return "card_\(suit)_\(rankPart)"
    }

    // MARK: - End

    private func endGame() {
        invalidateTimer()
        bgMusicPlayer?.stop()
        let result = GameResult(
            playerName: playerName,
            playerSide: playerSide,
            leftScore: leftScore,
            rightScore: rightScore
        )
        // Pick the celebratory or game-over sound based on who actually won.
        if result.winnerName == playerName {
            playWinSound()
        } else {
            playGameOverSound()
        }
        performSegue(withIdentifier: "showSummary", sender: result)
    }

    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if segue.identifier == "showSummary",
           let dest = segue.destination as? SummaryViewController,
           let result = sender as? GameResult {
            dest.result = result
        }
    }
}

struct GameResult {
    let playerName: String
    let playerSide: PlayerSide
    let leftScore: Int
    let rightScore: Int

    var winnerName: String {
        // House wins ties.
        if leftScore == rightScore { return "PC" }
        let westWon = leftScore > rightScore
        let playerIsWest = (playerSide == .west)
        let playerWon = (westWon && playerIsWest) || (!westWon && !playerIsWest)
        return playerWon ? playerName : "PC"
    }

    var winnerScore: Int {
        max(leftScore, rightScore)
    }
}
