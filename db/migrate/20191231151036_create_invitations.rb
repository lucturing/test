class CreateInvitations < ActiveRecord::Migration[6.0]
  def change
    create_table :invitations do |t|
      t.integer :sender_id, null: false
      t.string :email, null: false
      t.string :phone_number, null: false
      t.text :body, default: ''
      t.text :subject, default: ''
      t.datetime :delivered_at
      t.string :verification_code, null: false
      t.datetime :claimed_at

      t.timestamps
    end

    add_index :invitations, :sender_id
    add_index :invitations, :email
  end
end
