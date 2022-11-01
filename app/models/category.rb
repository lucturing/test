# == Schema Information
#
# Table name: categories
#
#  id              :bigint           not null, primary key
#  custom          :boolean          default(FALSE), not null
#  frequently_used :boolean          default(FALSE)
#  grouping        :string           default("spend"), not null
#  hashtag         :string           not null
#  name            :string           not null
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  relationship_id :integer
#  team_id         :bigint
#
# Indexes
#
#  index_categories_on_custom                               (custom)
#  index_categories_on_grouping                             (grouping)
#  index_categories_on_name                                 (name)
#  index_categories_on_name_and_relationship_id             (name,relationship_id) UNIQUE
#  index_categories_on_relationship_id                      (relationship_id)
#  index_categories_on_relationship_id_and_frequently_used  (relationship_id,frequently_used)
#  index_categories_on_team_id                              (team_id)
#  index_categories_on_team_id_and_name                     (team_id,name) UNIQUE
#
class Category < ApplicationRecord
  GROUPINGS = %w[spend deposit transfer]
  SOURCE_CATEGORIES = {
    spend: [
      'car',
      'cash',
      'credit card payment',
      'eating out',
      'education',
      'entertainment',
      'fees',
      'gifts & philanthropy',
      'groceries',
      'health',
      'personal care',
      'insurance',
      'kids',
      'loan payment',
      'other expense',
      'pets',
      'transportation',
      'ride share',
      'rent/mortgage',
      'shopping',
      'student loans',
      'taxes',
      'travel',
      'utilities',
      'work expenses'
    ],
    deposit: [
      'paycheck',
      'deposit transfer',
      'cash deposit',
      'interest',
      'other income'
    ],
    transfer: %w[transfer]
  }

  has_many :category_trackings

  belongs_to :relationship, optional: true
  belongs_to :team, optional: true
  has_many :accounts, through: :team

  before_create :ensure_hashtag
  before_save :ensure_hashtag
  before_save :ensure_name

  # validates :grouping, inclusion: GROUPINGS

  scope :spend, -> { where(grouping: 'spend') }
  scope :deposit, -> { where(grouping: 'deposit') }
  scope :transfer, -> { where(grouping: 'transfer') }
  scope :not_custom, -> { where(custom: false) }
  scope :custom, -> { where(custom: true) }
  scope :frequent, -> { where(frequently_used: true) }
  scope :for_user,
        ->(user) {
          where(relationship: user.relationships).or(where(team: user.teams))
        }

  def self.generate_for_team(team)
    unless team && team.id
      raise Exception.new('Must have a team to generate categories for')
    end

    SOURCE_CATEGORIES.map do |group, cats|
      cats.map do |cat_name|
        begin
          Category.create!(
            name: cat_name,
            grouping: group,
            custom: false,
            team: team
          )
        rescue ActiveRecord::RecordNotUnique
          next
        end
      end
    end
  end

  def ensure_hashtag
    self.hashtag = Hashtag.to_hashtag(name) unless hashtag.present?
  end

  def ensure_name
    self.name = self.name.downcase
  end
end
