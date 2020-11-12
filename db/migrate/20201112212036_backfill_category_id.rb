class BackfillCategoryId < ActiveRecord::Migration[6.0]
  def change
    Category.distinct(:name).map do |cat|
      Category.where(name: cat.name).update_all(name: cat.name.downcase)
    end
    Account.all.map do |account|
      if account.users.present?
        other = account.users.first.categories.find_by(name: 'other expense')
        account.trans.update_all(category_id: other.id)
      elsif ENV['SERVER_ENV'] != 'production'
        account.trans.destroy_all
      end
    end

    Tran.where(category_id: nil).map do |t|
      if t.account
        other = t.account.users.first.categories.find_by(name: 'other expense')
        t.update(category_id: other.id)
      elsif ENV['SERVER_ENV'] != 'production'
        t.destroy
      end
    end
  end
end
