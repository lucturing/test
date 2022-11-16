class Feature
  DEFAULTS = {
    'overview_charts' => false,
    'mobile_check_deposit' => false,
    'credit_card_reserve' => false,
    'mail_a_check' => false,
    'category_threshold_notif' => false,
    'bill_autopay' => false,
    'transaction_bill_matching' => false,
    'alert_rollups_v2' => false,
    'fbo_opt_in' => false,
    'fbo_migration' => false,
    'extended_liablities' => false,
    'mail_a_check_v2' => false,
    'personal_account' => false
  }

  def self.all
    DEFAULTS.keys
  end

  def self.on_by_default
    DEFAULTS.select { |name, on| on }.keys
  end

  def self.off_by_default
    DEFAULTS.select { |name, on| !on }.keys
  end
end
