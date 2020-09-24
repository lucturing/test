class MakeTpTypeNotNull < ActiveRecord::Migration[6.0]
  def change
    change_column :trans, :tp_type, :string, null: false
  end
end
