class AddOriginalDescriptionToTrans < ActiveRecord::Migration[6.0]
  def change
    add_column :trans, :original_description, :string
  end
end
