# == Schema Information
#
# Table name: rules
#
#  id              :bigint           not null, primary key
#  account_ids     :text             default([]), is an Array
#  deleted_at      :datetime
#  effect          :jsonb            not null
#  name_criteria   :string           not null
#  name_match_type :string           default("regexp"), not null
#  rule_type       :string           not null
#  source_type     :string
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  creator_id      :integer          not null
#  source_id       :integer
#
# Indexes
#
#  index_rules_on_account_ids                (account_ids) USING gin
#  index_rules_on_creator_id                 (creator_id)
#  index_rules_on_deleted_at                 (deleted_at)
#  index_rules_on_rule_type                  (rule_type)
#  index_rules_on_source_type_and_source_id  (source_type,source_id)
#
class Rule < ApplicationRecord
  include Migratable

  RULE_TYPES = %w[
    category
    spend_from_bill
    spend_from_goal
    spend_from_subaccount
    card_category
  ]
  belongs_to :source, polymorphic: true, optional: true
  belongs_to :team, optional: true
  belongs_to :creator, class_name: 'User'
  has_many :transaction_rules
  has_many :trans, through: :transaction_rules

  validates :account_ids,
            :name_criteria,
            :name_match_type,
            :creator_id,
            presence: true
  validates :rule_type, presence: true, inclusion: RULE_TYPES
  validate :effect_is_valid
  after_save :instrument_update, if: :for_card?

  scope :active, -> { where(deleted_at: nil) }
  scope :not_card, -> { where.not(source_type: Card.name) }
  scope :category, -> { where(rule_type: 'category') }

  class << self
    def for_team(team)
      where('account_ids @> ?::TEXT[]', "{#{team.account_ids.join(',')}}")
    end

    def for_account(account)
      where('account_ids @> ?', "{#{account.id}}")
    end

    def for_card(card)
      where(source: card)
    end
  end

  def for_card?
    source_type == Card.name
  end

  def instrument_update
    accounts.map(&:trigger_client_update)
  end

  def effect_is_valid
    if effect.respond_to?(:keys)
      effect.map do |e, val|
        if e.to_s.in?(%w[bill_id goal_id subaccount_id]) && !val.is_a?(Integer)
          errors.add(:effect, "#{e} must be an Integer")
        elsif e.to_s == 'category_id' && !val.is_a?(Integer)
          errors.add(:effect, "#{e} must be an Integer")
        elsif !e.to_s.in?(%w[bill_id goal_id category_id subaccount_id])
          errors.add(:effect, "#{e} is not a valid effect type")
        end
      end
    else
      errors.add(:effect, 'must be in the format of key-value pairs')
    end
  end

  def archive
    return true if deleted_at.present?
    update(deleted_at: Time.current)
  end

  def accounts
    @accounts ||= Account.where(id: account_ids)
  end

  def result_object
    field, id = effect.first

    if field == 'bill_id'
      Bill.find_by(id: id)
    elsif field == 'category_id'
      Category.find_by(id: id)
    elsif field == 'goal_id'
      Goal.find_by(id: id)
    elsif field == 'subaccount_id'
      Subaccount.find_by(id: id)
    else
      nil
    end
  end
end
