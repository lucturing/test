class AppKey

  KEYS = ["abc123"]

  def self.valid?(key)
    KEYS.include?(key)
  end
end