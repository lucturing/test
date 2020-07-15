class AddSsnLast4ToProfiles < ActiveRecord::Migration[6.0]
  def change
    add_column :profiles, :ssn_last_4, :string
  end
end
