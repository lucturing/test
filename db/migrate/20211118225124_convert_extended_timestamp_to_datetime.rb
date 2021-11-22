class ConvertExtendedTimestampToDatetime < ActiveRecord::Migration[6.1]
  def up
    add_column :trans, :bank_timestamp, :datetime
    add_index :trans, :bank_timestamp

    Tran.where.not(extended_timestamp: nil).find_each do |tx|
      tx.update(bank_timestamp: DateTime.parse(tx.extended_timestamp))
    end
  end

  def down
    change_column :trans, :extended_timestamp, :string
  end
end
