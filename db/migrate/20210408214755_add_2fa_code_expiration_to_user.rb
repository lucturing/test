class Add2faCodeExpirationToUser < ActiveRecord::Migration[6.1]
  def change
    add_column :users, :two_factor_code_issued_at, :datetime
  end
end
