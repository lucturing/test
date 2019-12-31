class AddPartnerPendingAttrsToUsers < ActiveRecord::Migration[6.0]
  def change
    add_column :users, :pending_partner_first_name, :string
    add_column :users, :pending_partner_last_name, :string
  end
end
