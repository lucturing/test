# == Schema Information
#
# Table name: teams
#
#  id                     :bigint           not null, primary key
#  archived_at            :datetime
#  archiver_type          :string
#  feature_adoption_level :integer          default(0), not null
#  feature_limited        :boolean          default(FALSE)
#  name                   :string           not null
#  created_at             :datetime         not null
#  updated_at             :datetime         not null
#  archiver_id            :integer
#  creator_id             :bigint
#  household_id           :integer
#
# Indexes
#
#  index_teams_on_archived_at   (archived_at)
#  index_teams_on_creator_id    (creator_id)
#  index_teams_on_household_id  (household_id)
#
# Foreign Keys
#
#  fk_rails_...  (creator_id => users.id)
#
class Team < ApplicationRecord
  include Migratable
  GROUP_TYPES = { INDIVIDUAL: 'individual', COUPLE: 'couple' }.freeze

  has_one :avatar,
          -> { where(deleted_at: nil) },
          class_name: 'Asset',
          as: :parent

  belongs_to :creator, class_name: 'User', foreign_key: :creator_id
  belongs_to :archiver, polymorphic: true, optional: true
  belongs_to :household, optional: true

  has_many :account_teams, dependent: :destroy
  has_many :accounts, through: :account_teams

  has_many :team_memberships, dependent: :destroy
  has_many :members, through: :team_memberships, source: :user

  has_many :categories

  has_many :feature_accesses, as: :owner
  has_many :features, through: :feature_accesses
  has_many :enabled_feature_accesses,
           -> { enabled },
           class_name: FeatureAccess.name,
           as: :owner
  has_many :enabled_features,
           through: :enabled_feature_accesses,
           source: :feature
  has_many :waitlist_signups, as: :member
  has_many :waitlists, through: :waitlist_signups
  has_many :subscriptions, through: :household

  after_save :instrument_update
  after_save :update_user_trackers
  after_create :generate_categories

  scope :active, -> { where(archived_at: nil) }
  scope :inactive, -> { where.not(archived_at: nil) }
  scope :with_open_accounts, -> { joins(:accounts).merge(Account.open) }
  scope :with_vip_accounts, -> { joins(:accounts).merge(Account.vip) }
  scope :joint, -> { joins(:accounts).merge(Account.joint) }
  scope :individual, -> { joins(:accounts).merge(Account.individual) }

  validates :feature_adoption_level,
            numericality: {
              greater_than_or_equal_to: 0,
              less_than_or_equal_to: 3
            }

  def has_feature?(feature_name)
    enabled_features.find_by(name: feature_name)&.enabled? || false
  end

  def active?
    archived_at.nil?
  end

  def push_updates_to?(user:, type:)
    user.team_memberships.find_by(team_id: id)&.send(type) || false
  end

  def group_type
    return GROUP_TYPES[:INDIVIDUAL] if accounts.individual.exists?
    GROUP_TYPES[:COUPLE]
  end

  def archived?
    archived_at.present?
  end

  def individual?
    group_type == GROUP_TYPES[:INDIVIDUAL]
  end

  def generate_categories
    Category.generate_for_team(self)
  end

  def default_category
    @default_category ||= new_or_existing_category(name: Tran::DEFAULT_CATEGORY)
  end

  def new_or_existing_category(params)
    Category.create_new_or_find_existing(params.merge(team: self))
  end

  def instrument_update
    if saved_change_to_name?
      members.each do |user|
        account_ids.map do |account_id|
          Notifications::Event.instrument(
            Notifications::Event::FUNDING_OPTIONS_UPDATED,
            account_id: account_id,
            user_id: user.id,
            async?: true
          )
        end
      end
    end
  end

  def update_user_trackers
    if saved_change_to_name?
      members.map do |u|
        Users::HiveSubscribeJob.perform_later(id: u.id, segments: ['user'])
      end
    end
  end

  def is_vip_for_month?(month: Date.today.month, year: Date.today.year)
    MonthlyAccountSnapshot.where(
      account: accounts,
      month: month,
      year: year,
      is_vip: true
    ).exists?
  end
end
