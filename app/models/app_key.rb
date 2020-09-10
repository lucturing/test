class AppKey
  KEYS = %w[abc123 aaeed9f00325fa8c2c4994c94291bb8c]

  def self.valid?(key)
    KEYS.include?(key)
  end
end
