class BackfillZetaPayBooleanOnAccounts < ActiveRecord::Migration[7.0]
  def change
    Account.update_all("zeta_pay_eligible = (account_type = 'individual')")
  end
end
