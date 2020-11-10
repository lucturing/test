class SeedMasterCategories < ActiveRecord::Migration[6.0]
  def up
    [
      'Car',
      'Cash',
      'Credit Card Payment',
      'Eating Out',
      'Education',
      'Entertainment',
      'Fees',
      'Gifts & Philanthropy',
      'Groceries',
      'Health',
      'Personal Care',
      'Insurance',
      'Kids',
      'Loan Payment',
      'Other Expense',
      'Pets',
      'Transportation',
      'Ride Share',
      'Rent/Mortgage',
      'Shopping',
      'Student Loans',
      'Taxes',
      'Travel',
      'Investment/Retirement',
      'Utilities',
      'Work Expenses'
    ].map do |name|
      Category.create!(name: name, custom: false, grouping: 'spend')
    end

    ['Paycheck', 'Deposit Transfer', 'Cash Deposit'].map do |name|
      Category.create!(name: name, custom: false, grouping: 'deposit')
    end

    %w[Transfer].map do |name|
      Category.create!(name: name, custom: false, grouping: 'Transfer')
    end

    user_ids = User.pluck(:id)
    Category.all.map do |cat|
      user_ids.map do |id|
        UserCategory.create!(user_id: id, category_id: cat.id)
      end
    end
  end

  def down
    Category.delete_all
    UserCategory.delete_all
  end
end
