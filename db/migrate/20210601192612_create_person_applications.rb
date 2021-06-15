class CreatePersonApplications < ActiveRecord::Migration[6.1]
  def change
    create_table :person_applications do |t|
      t.integer :user_id, null: false
      t.string :external_id
      t.datetime :submitted_at
      t.string :bank_client, null: false, default: 'miser'

      t.timestamps
    end

    add_index :person_applications, :user_id
    add_index :person_applications, :external_id
  end
end
