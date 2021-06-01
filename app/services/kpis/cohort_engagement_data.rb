module Kpis
  class CohortEngagementData < Base
    attr_reader :range_start, :range_end, :cohort

    def initialize(cohort:, range_start: nil, range_end: nil)
      @range_start = range_start
      @range_end = range_end
      @cohort = cohort
    end

    def present
      {
        apps_submitted_ct: apps_submitted.count,
        apps_approved_ct: apps_approved.count,
        apps_rejected_ct: apps_rejected.count,
        apps_manual_review_ct: apps_manually_reviewed.count,
        avg_to_submit_days: avg(days_to_submit_app_collection, round: true),
        avg_to_approval_days:
          median(days_to_submit_app_collection, round: true),
        accounts_funded_perc: accounts_funded_perc,
        accounts_with_transaction_ct: accounts_ids_with_transactions.count,
        avg_engagement_per_couple_days:
          avg(days_couple_engaged_collection, round: true),
        med_engagement_per_couple_days:
          median(days_couple_engaged_collection, round: true),
        couples_with_active_goals_ct: couples_with_active_goals_ct,
        avg_active_goals_per_couple_ct: avg(active_goals_per_couple_collection),
        med_active_goals_per_couple_ct:
          median(active_goals_per_couple_collection),
        couples_who_sent_memos_ct: couples_who_sent_memos_ct,
        couples_with_bill_reserve_ct: couples_with_bill_reserve_ct,
        couples_with_recurring_credit_ct: couples_with_recurring_credit_ct,
        avg_recurring_credit_amount_in_cents: avg(recurring_credit_amounts),
        med_recurring_credit_amount_in_cents: median(recurring_credit_amounts),
        baas_interchange_in_cents: baas_interchange_in_cents,
        baas_app_fees_in_cents: baas_app_fees_in_cents,
        baas_account_fees_in_cents: baas_account_fees_in_cents,
        baas_card_fees_in_cents: baas_card_fees_in_cents
      }
    end

    def cohort_obj
      Cohort.find_by(name: cohort)
    end

    def user_ids
      @user_ids ||= User.where(cohort_id: cohort_obj.id).pluck(:id)
    end

    def accounts
      @accounts ||= Account.joins(:users).where(users: { id: user_ids })
    end

    def relationships
      @relationships ||= Relationship.where(primary_user_id: user_ids)
    end

    def transactions
      @transactions ||=
        Tran.real.where(
          account_id: accounts.pluck(:id), occurred_at: range_start..range_end
        )
    end

    def cards_created
      @cards_created ||=
        Card.not_demo.where(
          created_at: range_start..range_end, user_id: user_ids
        )
    end

    def unperformant_account_applications
      @unperformant_account_applications ||=
        AccountApplication.not_demo.where(created_at: range_start..range_end)
          .select { |app| app.users.first&.cohort_id == cohort_obj.id }
    end

    def apps_submitted
      @apps_submitted ||=
        AccountApplication.where(
          id: unperformant_account_applications.map(&:id)
        )
    end

    def apps_approved
      apps_submitted.where(
        status: Vault::Interfaces::Treasury::Apply::APPROVED_STATUS
      )
    end

    def apps_rejected
      apps_submitted.where(
        status: Vault::Interfaces::Treasury::Apply::REJECTED_STATUS
      )
    end

    def apps_manually_reviewed
      apps_submitted.where(
        status: Vault::Interfaces::Treasury::Apply::MANUAL_REVIEW
      )
    end

    def days_to_submit_app_collection
      return @days_to_submit_app_collection if @days_to_submit_app_collection
      @days_to_submit_app_collection = []
      apps_submitted.map do |app|
        first_user = app.users.sort_by(&:created_at).first
        diff = app.created_at.to_i - first_user.created_at.to_i
        @days_to_submit_app_collection << diff.to_f / 60 / 60 / 24 # in days
      end
      @days_to_submit_app_collection
    end

    def accounts_funded_perc
      funded_ct = accounts.where.not(initially_funded_at: nil).count
      ('%.2f' % ((funded_ct.to_f / accounts.count) * 100)).to_f
    end

    def accounts_ids_with_transactions
      transactions.not_hold.distinct(:account_id).pluck(:account_id)
    end

    def days_couple_engaged_collection
      return @days_couple_engaged_collection if @days_couple_engaged_collection
      @days_couple_engaged_collection = []
      relationships.map do |rel|
        @days_couple_engaged_collection <<
          AnalyticsEvent.where(
            reportable_identity_id:
              rel.users.map { |u| u.reportable_identity&.id }.compact,
            created_at: range_start..range_end
          ).group('DATE(created_at)').pluck('DATE(created_at)').count
      end
      @days_couple_engaged_collection
    end

    def active_goals_per_couple_collection
      if @active_goals_per_couple_collection
        return @active_goals_per_couple_collection
      end
      @active_goals_per_couple_collection = []
      relationships.map do |rel|
        @active_goals_per_couple_collection <<
          Goal.where(creator_id: rel.user_ids).includes(:goal_ledger_items)
            .select { |g| g.balance_in_cents > 0 }.count
      end
      @active_goals_per_couple_collection
    end

    def couples_with_active_goals_ct
      active_goals_per_couple_collection.select { |c| c > 0 }.count
    end

    def couples_who_sent_memos_ct
      couples = []
      relationships.map do |rel|
        if Comment.where(
             conversation_id:
               Conversation.where(
                 helpdesk: false, code: Conversation::GENERAL_CODE
               ),
             creator_id: rel.user_ids
           ).exists?
          couples << rel.id
        end
      end
      couples.count
    end

    def couples_with_bill_reserve_ct
      accounts.where('bill_reserve_target_in_cents > ?', 0).count
    end

    def couples_with_recurring_credit_ct
      couples = []
      relationships.map do |rel|
        if RecurringTransfer.where(
             from_type: 'Counterparty', creator_id: rel.user_ids
           ).exists?
          couples << rel.id
        end
      end
      couples.count
    end

    def recurring_credit_amounts
      @recurring_credits ||=
        RecurringTransfer.where(from_type: 'Counterparty', creator_id: user_ids)
          .pluck(:amount_in_cents)
    end

    def baas_interchange_in_cents
      (transactions.hold.sum(:amount_in_cents).to_i.abs * INTERCHANGE_RATE).to_i
    end

    def baas_app_fees_in_cents
      apps_submitted.count * FEE_PER_APP_IN_CENTS
    end

    def baas_account_fees_in_cents
      accounts.count * FEE_PER_ACCOUNT_IN_CENTS
    end

    def baas_card_fees_in_cents
      cards_created.count * FEE_PER_CARD_IN_CENTS
    end
  end
end
