class CreateWaitlists < ActiveRecord::Migration[6.0]
  def change
    create_table :waitlists do |t|
      t.string :name, null: false

      t.timestamps
    end

    add_index :waitlists, :name

    Waitlist.create(name: 'bills')
    Waitlist.create(name: 'savings_goals')
    Waitlist.create(name: 'mail_a_check')
  end
end
