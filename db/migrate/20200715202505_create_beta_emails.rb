class CreateBetaEmails < ActiveRecord::Migration[6.0]
  def change
    create_table :beta_emails do |t|
      t.string :email, null: false
      t.integer :creator_id, null: false
      t.string :creator_type, null: false

      t.timestamps
    end

    add_index :beta_emails, :email
  end
end
