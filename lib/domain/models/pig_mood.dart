/// Expressive mood states for the 3D piggy bank centerpiece.
enum PigMood {
  /// Calm, gently breathing and blinking.
  idle,

  /// Looking eagerly toward a hovered coin or banknote.
  curious,

  /// Joyful reaction right after a coin or small banknote drops in.
  happy,

  /// Extra celebratory reaction for mid banknotes or reaching the goal.
  ecstatic,

  /// Adoring 3D heart-eyes reaction when depositing ฿100 (฿100–฿499).
  heartEyes,

  /// Blazing low-FPS hand-drawn fire eyes & body flames when depositing ฿500 (฿500–฿999).
  fireBlaze,

  /// Cartoon bulging 3D "$" eyes, rainbow aura & inflated shock when depositing >= ฿1,000.
  shockedRich,

  /// Playful squishy reaction while being stretched like rubber.
  stretched,
}
