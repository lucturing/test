class CreateKycData < ActiveRecord::Migration[6.1]
  def change
    create_table :kyc_data do |t|
      t.integer :person_application_id
      t.string :object_id
      t.jsonb :middesk_full
      t.jsonb :middesk
      t.string :apply_true
      t.datetime :external_updated_at
      t.string :external_id
      t.jsonb :alloy_full
      t.jsonb :alloy
      t.datetime :external_created_at

      t.timestamps
    end

    add_index :kyc_data, :person_application_id
    add_index :kyc_data, :object_id, unique: true
    add_index :kyc_data, :external_id, unique: true
  end
end
