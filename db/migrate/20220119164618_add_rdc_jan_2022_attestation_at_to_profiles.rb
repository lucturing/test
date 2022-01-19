class AddRdcJan2022AttestationAtToProfiles < ActiveRecord::Migration[6.1]
  def change
    add_column :profiles, :rdc_jan_2022_attestation_at, :datetime
  end
end
