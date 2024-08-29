class AddSubmittedPayloadToPersonApplications < ActiveRecord::Migration[7.0]
  def change
    add_column :person_applications, :submitted_payload, :jsonb, null: false, default: {}
  end
end
