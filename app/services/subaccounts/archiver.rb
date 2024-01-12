module Subaccounts
  class Archiver
    attr_reader :subaccount,
                :archiver,
                :skip_notifications,
                :xfer,
                :archive_type

    def initialize(
      subaccount:,
      archiver: nil,
      skip_notifications: false,
      archive_type: 'hard'
    )
      @subaccount = subaccount
      @archiver = archiver
      @archive_type = archive_type
    end

    def process
      Subaccounts::UpcomingTransferCanceler.new(
        subaccount: subaccount,
        skip_notifications: skip_notifications,
        canceler: archiver
      ).process

      return false unless transfer_funds_to_checking
      return false unless remove_from_automations

      if archive_type == 'hard'
        subaccount.update(archiver: archiver, archived_at: Time.now.utc)
      elsif archive_type == 'soft'
        subaccount.update(archiver: archiver, soft_archived_at: Time.now.utc)
      end
    end

    private

    def primary_account
      @primary_account ||= subaccount.account
    end

    def transfer_funds_to_checking
      return true if subaccount.balance_in_cents == 0
      @xfer =
        Transfer.create(
          amount_in_cents: subaccount.balance_in_cents,
          creator: archiver,
          from: subaccount,
          to: primary_account,
          service: ::Transfer::ON_DEMAND_SERVICE,
          skip_notifications: skip_notifications,
          process_on: Date.today
        )
      Transfers::Processor.new(transfer: xfer).process
      xfer.reload.status == 'sent'
    end

    def remove_from_automations
      subaccount
        .targeting_automation_instances
        .unprocessed
        .not_canceled
        .not_expired
        .not_errored
        .each do |pi|
          pi.automation_disbursements.where(target: subaccount).map(&:destroy)
        end

      subaccount.targeting_automation_rules.each do |rule|
        rule.automation_disbursements.where(target: subaccount).map(&:destroy)
        if rule.reload.automation_disbursements.empty?
          rule.automation.deactivate!
        end
      end
    end
  end
end
