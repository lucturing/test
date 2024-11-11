class BackfillOriginalAccountType < ActiveRecord::Migration[7.0]
  def change
    Account.update_all('original_account_type = account_type')
    Account.update_all('account_type_updated_at = created_at')
  end
end
