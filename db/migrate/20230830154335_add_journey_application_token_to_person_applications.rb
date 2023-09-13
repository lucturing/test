class AddJourneyApplicationTokenToPersonApplications < ActiveRecord::Migration[7.0]
  def change
    add_column :person_applications, :kyc_journey_token, :string
    add_index :person_applications, :kyc_journey_token
    add_column :person_applications, :kyc_journey_status, :string
  end
end
