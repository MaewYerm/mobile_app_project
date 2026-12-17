/// Emotional state of the interactive 3D piggy bank centerpiece.
enum PigMood {
  /// Calm breathing state waiting for money.
  idle,

  /// Looking up eagerly when the user hovers over a floating coin or banknote.
  curious,

  /// Joyful jump and grin when a coin, banknote, or pet lands.
  happy,

  /// Extra celebratory sparkle when reaching a savings goal or large check.
  ecstatic,

  /// Adorable 3D heart-eyes emotion triggered when depositing ฿100–฿499.
  heartEyes,

  /// Blazing low-FPS hand-drawn fire eyes & body/screen flames when depositing ฿500–฿999.
  fireBlaze,

  /// Surreal cartoon shock with bulging 3D "$" eyes, rainbow aura, and money rain (>= ฿1,000).
  shockedRich,

  /// Droopy sad expression triggered when withdrawing up to ฿500.
  sad,

  /// Cartoon crying expression with streaming tears triggered when withdrawing > ฿500.
  crying,
}
