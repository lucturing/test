class BackfillAccountFeatures < ActiveRecord::Migration[6.1]
  def up
    Bank.find_by(bank_client: :miser).accounts.update_all(
      enabled_bank_features: %w[
        billpay_ach
        billpay_check
        mrdc
        physical cards
      ]
    )
    Bank.find_by(bank_client: :fbo).accounts.update_all(
      enabled_bank_features: %w[
        billpay_ach
        physical cards
        virtual cards
      ]
    )
  end

  def down
    # no-op
  end
end
