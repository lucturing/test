class AddAttToProfiles < ActiveRecord::Migration[6.1]
  def change
    add_column :profiles, :dec_2021_attestation_at, :datetime
  end
end
