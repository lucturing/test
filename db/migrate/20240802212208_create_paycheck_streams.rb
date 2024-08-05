class CreatePaycheckStreams < ActiveRecord::Migration[7.0]
  def change
    create_table :paycheck_streams do |t|
      t.references :account, null: false
      t.string :name, null: false
      t.string :company_desc, null: false
      t.string :company_external_id, null: false
      t.string :frequency, null: false
      t.integer :day_one, null: false
      t.integer :day_two
      t.date :first_occurrence_at, null: false
      t.date :last_occurrence_at, null: false

      t.references :recurring_deposit
      t.references :owner
      t.string :company_name
      t.datetime :archived_at

      t.timestamps
    end

    add_index :paycheck_streams, :archived_at
    add_index :paycheck_streams,
              %i[company_external_id name account_id],
              unique: true,
              name: 'index_paycheck_streams_on_company_id_and_name_and_account_id'
  end
end
