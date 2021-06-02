class AddIndexOnDisplayAndCreatedToTran < ActiveRecord::Migration[6.1]
  def change
    add_index :trans, %i[display_date created_at]
  end
end
