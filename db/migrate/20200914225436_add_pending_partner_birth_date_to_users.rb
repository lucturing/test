class AddPendingPartnerBirthDateToUsers < ActiveRecord::Migration[6.0]
  def change
    add_column :users, :pending_partner_date_of_birth, :date
  end
end
