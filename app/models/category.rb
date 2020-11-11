# == Schema Information
#
# Table name: categories
#
#  id              :bigint           not null, primary key
#  custom          :boolean          default(FALSE), not null
#  grouping        :string           default("spend"), not null
#  hashtag         :string           not null
#  name            :string           not null
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  relationship_id :integer          not null
#
# Indexes
#
#  index_categories_on_custom                    (custom)
#  index_categories_on_grouping                  (grouping)
#  index_categories_on_name                      (name)
#  index_categories_on_name_and_relationship_id  (name,relationship_id) UNIQUE
#  index_categories_on_relationship_id           (relationship_id)
#
class Category < ApplicationRecord
  GROUPINGS = %w[spend deposit transfer]
  SOURCE_CATEGORIES = {
    spend: [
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
    ],
    deposit: ['Paycheck', 'Deposit Transfer', 'Cash Deposit'],
    transfer: %w[Transfer]
  }

  belongs_to :relationship

  before_create :ensure_hashtag
  before_save :ensure_hashtag

  # validates :grouping, inclusion: GROUPINGS

  scope :spend, -> { where(grouping: 'spend') }
  scope :deposit, -> { where(grouping: 'deposit') }
  scope :transfer, -> { where(grouping: 'transfer') }
  scope :not_custom, -> { where(custom: false) }
  scope :custom, -> { where(custom: true) }

  def self.generate_for_relationship(rel)
    unless rel && rel.id
      raise Exception.new('Must have a relationship to generate categories for')
    end
    SOURCE_CATEGORIES.map do |group, cats|
      cats.map do |cat_name|
        Category.create(
          name: cat_name,
          grouping: group,
          custom: false,
          relationship_id: rel.id
        )
      end
    end
  end

  def ensure_hashtag
    self.hashtag = Hashtag.to_hashtag(name) unless hashtag.present?
  end
end
