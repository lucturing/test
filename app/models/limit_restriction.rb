# == Schema Information
#
# Table name: limit_restrictions
#
#  id                  :bigint           not null, primary key
#  activate_on         :date             not null
#  activated_at        :datetime
#  amount_in_cents     :integer          not null
#  creator_notes       :string           not null
#  creator_type        :string           not null
#  deactivate_on       :date
#  deactivated_at      :datetime
#  limit_type          :string           not null
#  limited_object_type :string           not null
#  period              :string           not null
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#  creator_id          :integer          not null
#  limited_object_id   :integer          not null
#
# Indexes
#
#  index_limit_restrictions_on_activate_on                      (activate_on)
#  index_limit_restrictions_on_activated_at                     (activated_at)
#  index_limit_restrictions_on_activated_at_and_deactivated_at  (activated_at,deactivated_at)
#  index_limit_restrictions_on_deactivate_on                    (deactivate_on)
#  index_limit_restrictions_on_deactivated_at                   (deactivated_at)
#  index_limit_restrictions_on_limit_type                       (limit_type)
#  index_limit_restrictions_on_period                           (period)
#  limit_restrictions_type_lookup                               (limited_object_type,limited_object_id,limit_type)
#
class LimitRestriction < ApplicationRecord
  ACH_CREDIT_KEY = 'ach_credit'
  ACH_DEBIT_KEY = 'ach_debit'
  BOOK_KEY = 'book'
  MRDC_KEY = 'mrdc'
  WIRE_KEY = 'wire'
  ZETA_ACH_KEY = 'zeta_ach'
  ZETA_BOOK_KEY = 'zeta_book'
  UNLIMITED_LIMIT_TYPES = [BOOK_KEY, ZETA_ACH_KEY, ZETA_BOOK_KEY]

  LIMITED_LIMIT_TYPES = [ACH_CREDIT_KEY, ACH_DEBIT_KEY, MRDC_KEY, WIRE_KEY]

  ALL_LIMIT_TYPES = (LIMITED_LIMIT_TYPES + UNLIMITED_LIMIT_TYPES).uniq

  VALID_PERIODS = %w[day week month]

  belongs_to :limited_object, polymorphic: true
  belongs_to :creator, polymorphic: true

  validates_presence_of :activate_on,
                        :amount_in_cents,
                        :creator_notes,
                        :creator_type,
                        :creator_id,
                        :limited_object_type,
                        :limited_object_id,
                        :limit_type,
                        :period

  validates :amount_in_cents,
            numericality: {
              only_integer: true,
              greater_than_or_equal_to: 0
            }

  has_paper_trail on: %i[update destroy], ignore: %i[created_at updated_at]

  scope :not_deactivated, -> { where(deactivated_at: nil) }
  scope :active, -> { not_deactivated.where('activated_at <= ?', Time.current) }

  class << self
    def limited_limit_type?(lt)
      unless lt.in?(ALL_LIMIT_TYPES)
        raise Exception.new("#{lt} is not a valid limit type")
      end
      LIMITED_LIMIT_TYPES.include?(lt.to_s.downcase)
    end

    def range_for(period)
      if period == 'day'
        (Date.current - 1.day).beginning_of_day..Date.current.end_of_day
      elsif period == 'week'
        (Date.current - 7.day).beginning_of_day..Date.current.end_of_day
      elsif period == 'month'
        (Date.current - 30.day).beginning_of_day..Date.current.end_of_day
      end
    end
  end

  def activate!
    return false if activate_on > Date.current
    return false if deactivated_at
    return false if deactivate_on && deactivate_on <= Date.current
    update(activated_at: activated_at || Time.current)
  end

  def deactivate!
    return false if !activated_at
    update(deactivated_at: deactivated_at || Time.current)
  end

  def reactivate!
    return false if !deactivated_at
    update(deactivated_at: nil)
  end

  def siblings
    LimitRestriction.where(
      limited_object: limited_object,
      limit_type: limit_type,
      period: period
    )
  end
end
