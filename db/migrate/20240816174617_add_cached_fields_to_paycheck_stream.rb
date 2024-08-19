class AddCachedFieldsToPaycheckStream < ActiveRecord::Migration[7.0]
  def change
    add_column :paycheck_streams, :average_amount_in_cents, :integer
    add_column :paycheck_streams, :latest_amount_in_cents, :integer
    add_reference :paycheck_streams, :archiver, polymorphic: true
  end
end
