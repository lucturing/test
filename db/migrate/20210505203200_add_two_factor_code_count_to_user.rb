class AddTwoFactorCodeCountToUser < ActiveRecord::Migration[6.1]
  def change
    add_column :users, :failed_two_factor_code_count, :integer, default: 0
  end
end
