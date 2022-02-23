# DEPRECATED: Retaining as reference for future account migrations
module FboMigration
  module Migrators
    class MoveMoney < Base
      include ApplicationHelper

      # BEGINNING_STATUS = FboPendingMigration.statuses[:move_money_started]
      # SUCCESS_STATUS = FboPendingMigration.statuses[:move_money_completed]
      # ERROR_STATUS = FboPendingMigration.statuses[:move_money_error]
      BEGINNING_STATUS = nil
      SUCCESS_STATUS = nil
      ERROR_STATUS = nil

      def process
        RedisMutex.with_lock(key) do
          update_fbo_migration do
            return if money_already_moved?
            archive_old_subaccounts
            schedule_balance_transfer
            archive_old_bills
            ensure_team_limited
          end
        end
        errors.blank?
      end

      private

      def key
        "#{self.class.name}.#{from_account.id}"
      end

      def money_already_moved?
        IdempotencyKey.create(key: key, location: self.class.name)
        false
      rescue ActiveRecord::RecordNotUnique
        true
      end

      def archive_old_bills
        from_account
          .bills
          .active
          .joins(:object_migration_to)
          .find_each do |bill|
            ::Bills::Destroyer
              .new(bill: bill, user: user)
              .process(destroy_external_account: false)

            bill.bill_counterparty&.mark_deleted(deleter: user)
          end
      end

      def archive_old_subaccounts
        from_account
          .goals
          .joins(:object_migration_to)
          .active
          .map do |goal|
            Goals::Archiver.new(
              goal: goal,
              user: goal.creator,
              skip_notifications: true
            ).process
          end
      end

      def ensure_team_limited
        FboMigration::Migrators::EnsureTeamLimited.new(
          user: user,
          from_account: from_account
        ).process
        from_account.team.update!(name: 'Old Account')
      end

      def error_message(e)
        "Unable to schedule transfer for #{cents_to_dollars_string funding_calculator.total_to_transfer}. #{e}"
      end

      def schedule_balance_transfer
        return unless funding_calculator.total_to_transfer > 0

        xfer_record = balance_transfer.create
        if balance_transfer.errors.present?
          raise FboMigration::Error, balance_transfer.errors
        else
          to_account.update!(funding_transfer_id: xfer_record.id)
        end
      end

      def balance_transfer
        @balance_transfer ||=
          ::Transfers::Creator.new(
            data: {
              account: from_account,
              amount_in_cents: funding_calculator.total_to_transfer,
              from_type: from_account.class.name,
              from_id: from_account.id,
              to_type: to_account.class.name,
              to_id: to_account.id,
              process_on: Date.current,
              bypass_ach_limit: true,
              service: Transfer::SAMEDAY_SERVICE,
              skip_notifications: true
            },
            user: user
          )
      end

      def funding_calculator
        FboMigration::FundsTransferCalculator.for(from_account)
      end

      def active_subaccounts
        from_account.subaccounts.active.reload
      end
    end
  end
end
