class BillSuggestion
  DEFAULT_CATEGORY = 'Custom'

  attr_reader :item

  delegate :id,
           :source,
           :bureau_vendor_id,
           :bureau_vendor_matcher_id,
           :bureau_category,
           :bureau_emoji,
           to: :item

  def initialize(plaid_recurring_stream:)
    @item = plaid_recurring_stream
  end

  def day_one
    starts_on.day
  end

  def day_two
    second_starts_on&.day
  end

  def month_one
    starts_on.month
  end

  def month_two
    second_starts_on&.month
  end

  def last_date
    item.last_date || 1.day.from_now.to_date
  end

  def starts_on
    modified = last_date
    modified += modifier while modified < Date.today
    modified
  end

  def second_starts_on
    return nil unless frequency == 'semi_monthly'

    # arbitrarily using 2 weeks just to space it from starts_on, we dont
    # get a date thats not the last date to use to figure out the proper
    # spacing between first and second dates.
    starts_on + 2.weeks
  end

  # needs kept in sync w/ expected mobile categories
  def category
    bureau_category ||
      if item.category_id
        cat = PlaidCategory.find_by_id(item.category_id)
        cat ? cat['bill_type'] || DEFAULT_CATEGORY : DEFAULT_CATEGORY
      elsif item.category&.first
        zeta_category_map[item.category.first] || DEFAULT_CATEGORY
      else
        DEFAULT_CATEGORY
      end
  end

  def emoji
    bureau_emoji || emoji_map[zeta_category_map[category]] || emoji_map[DEFAULT_CATEGORY]
  end

  def frequency
    case item.frequency
    when 'WEEKLY'
      'weekly'
    when 'BIWEEKLY'
      'every_other_week'
    when 'SEMI_MONTHLY'
      'semi_monthly'
    when 'MONTHLY'
      'monthly'
    when 'ANNUALLY'
      'yearly'
    else
      'monthly'
    end
  end

  def name
    item.merchant_name || item.description
  end

  def amount_in_cents
    item.last_amount_in_cents || item.average_amount_in_cents
  end

  def zeta_category_map
    {
      'car' => 'Other',
      'credit card payment' => 'Credit Cards',
      'education' => 'Other',
      'entertainment' => 'Other',
      'fees' => 'Subscriptions',
      'gifts & philanthropy' => 'Subscriptions',
      'groceries' => 'Food',
      'health' => 'Health',
      'personal care' => 'Health',
      'insurance' => 'Insurance',
      'kids' => 'Kids',
      'loan payment' => 'Loans',
      'other expense' => 'Custom',
      'pets' => 'Health',
      'transportation' => 'Other',
      'rent/mortgage' => 'Rent',
      'shopping' => 'Other',
      'student loans' => 'Loans',
      'taxes' => 'Taxes',
      'travel' => 'Other',
      'utilities' => 'Utilities',
      'work expenses' => 'Subscriptions'
    }
  end

  private

  def modifier
    RecurringSchedule.new(obj: OpenStruct.new(frequency:)).modifier
  end

  def emoji_map
    {
      'Entertainment' => '📺',
      'Rent' => '🛏️',
      'Mortgage' => '🏡',
      'Utilities' => '🔋',
      'Health' => '🚑',
      'Kids' => '🍼',
      'Subscriptions' => '🎟️',
      'Insurance' => '🌂',
      'Loans' => '💰',
      'Credit cards' => '💳',
      'Food' => '🍽',
      'Taxes' => '💵',
      'Other' => '💸',
      'Custom' => '🦄'
    }
  end
end
