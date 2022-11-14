class SetDefaultOnExistingCardProducts < ActiveRecord::Migration[6.1]
  def change
    CardProduct.update_all(default: true)
  end
end
