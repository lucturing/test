class AutomationInstanceTransfer
  attr_reader :automation_instance
  delegate :amount_in_cents,
           :created_at,
           :automation,
           :process_on,
           :status,
           :updated_at,
           :error_message,
           to: :automation_instance,
           allow_nil: true
  delegate :creator, :creator_id, :frequency, to: :automation, allow_nil: true

  def initialize(automation_instance)
    @automation_instance = automation_instance
  end

  def serialize(user = nil)
    OpenStruct.new(
      id: id,
      account_direction: account_direction,
      amount_in_cents: amount_in_cents,
      automation_id: automation.id,
      automation_name: automation.name,
      automation_type: automation.class.name,
      automation: automation,
      canceled_at: canceled_at,
      canceled_by_user: canceled_by_user,
      cancelation_code: cancelation_code,
      completion_estimate: completion_estimate,
      created_at: created_at,
      creator: creator,
      creator_id: creator_id,
      editable?: editable?,
      eligible_for_retry?: eligible_for_retry?,
      error: error,
      error_cta: error_cta,
      error_location: error_location,
      error_message: error_message,
      expected_hold_days: expected_hold_days,
      frequency: frequency,
      from_bill_payment?: from_bill_payment?,
      from_type: from_type,
      from: from,
      include_full_available_account_balance:
        include_full_available_account_balance,
      limit_type: limit_type,
      memo: memo,
      notes: notes,
      owner: owner,
      # DEPRECATED
      paycheck_id: automation.id,
      paycheck_name: automation.name,
      paycheck_type: automation.class.name,
      paycheck: automation,
      # END DEPRECATED
      process_on: process_on,
      processed_at: processed_at,
      retryable_by_user?: retryable_by_user?(user),
      source: source,
      # align with transfer status
      status:
        status == AutomationInstance.statuses[:errored] ? 'error' : status,
      to_type: to_type,
      to: to,
      updated_at: updated_at
    )
  end

  def ==(other)
    return false unless other.present? && other.respond_to?(:serialize)
    other.serialize == serialize
  end

  def id
    "automation_instance_#{automation_instance.id}"
  end

  def account_direction
    'debit'
  end

  def canceled_at
    # TODO: Should record the time the instance was expired/canceled on the record.
    if automation_instance.canceled? || automation_instance.expired?
      processed_at || updated_at
    end
  end

  def canceled_by_user
    # TODO: Check status of automation instance for cancellation
    false
  end

  def cancelation_code
    nil
  end

  def completion_estimate
    automation_instance.process_on
  end

  def editable?
    # TODO: Once we allow instance editing, this should be true until the instance is processed
    false
  end

  def eligible_for_retry?
    retryable_by_user?(nil)
  end

  def disbursements
    [
      OpenStruct.new(
        id: SecureRandom.uuid,
        effects: automation_instance.processable_disbursements
      )
    ]
  end

  def error
    # check results JSON for errors, return nil if none
    nil
  end

  def error_cta
    nil
  end

  def error_location
    nil
  end

  def error_message
    nil
  end

  def expected_hold_days
    nil
  end

  def from_bill_payment?
    false
  end

  def from_type
    automation.account.class.name
  end

  def from
    automation.account
  end

  def from_account
    automation.account
  end

  def include_full_available_account_balance
    true
  end

  def limit_type
    LimitRestriction::AUTOMATION_ACH_CREDIT_KEY
  end

  def memo
    nil
  end

  def notes
    automation.name
  end

  def owner
    automation.owner || automation.creator
  end

  def owner_avatar_url
    owner&.profile&.avatar&.url
  end

  def processed_at
    return nil if automation_instance.pending?

    # TODO: Should record the time the instance was expired/canceled on the record.
    automation_instance.processed_at || updated_at
  end

  def provider
    # IDK TBH
    nil
  end

  def recurring_transfer
    nil
  end

  def retryable_by_user?(user)
    # TODO: Un-retryable by user for the time being
    false
  end

  def returned_error_object
    OpenStruct.new
  end

  def service
    BatchTracker::SAMEDAY_TRANSFER_KEY
  end

  def source
    automation_instance
  end

  def source_type
    AutomationInstance.name
  end

  def to
    automation.account
  end

  def to_type
    Account.name
  end

  def to_id
    automation.account.id
  end

  def tp_id
    nil
  end

  def trans
    [] # TODO: Transactions related to the disbursements when available
  end
  def tp_error
    nil
  end

  def context
    'automation'
  end
end
