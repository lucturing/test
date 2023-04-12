require 'rails_helper'

RSpec.describe Accounts::DirectDeposit::ReminderJob, type: :job do
  include ActiveJob::TestHelper
  let!(:account) { create(:account) }
  let!(:user) { account.users.first }
  let!(:partner) { account.users.second }

  let(:event_name) { 'direct_deposit_reminder' }
  let(:perform) { described_class.new.perform }

  it 'enqueues the job' do
    expect { described_class.perform_later }.to change(
      ActiveJob::Base.queue_adapter.enqueued_jobs,
      :size
    ).by(1)
  end

  it 'is in low queue' do
    expect(described_class.new.queue_name).to eq('low')
  end

  it 'creates an activity event for accounts opened 3 days ago with no detected direct deposit' do
    account.update(created_at: 3.days.ago.beginning_of_day)
    account.users.each do |user|
      expect(ActivityEvent).to receive(:create)
        .with(
          event: event_name,
          user: user,
          meta: {
            account_id: account.id,
            push_part: 'pt_1'
          }
        )
        .and_call_original
    end
    perform
  end

  it 'creates an activity event for accounts two days after first funding transaction posts' do
    account.update(initially_funded_at: 2.days.ago.beginning_of_day)

    mail_obj =
      Mailchimp::Journeys.new(
        user: user,
        journey_name: 'direct_deposit_reminder_journey_pt1'
      )

    partner_mail_obj =
      Mailchimp::Journeys.new(
        user: partner,
        journey_name: 'direct_deposit_reminder_journey_pt1'
      )

    expect(mail_obj).to receive(:process).and_call_original
    expect(Mailchimp::Journeys).to receive(:new).with(
      user: user,
      journey_name: 'direct_deposit_reminder_journey_pt1'
    ).and_return mail_obj

    expect(partner_mail_obj).to receive(:process).and_call_original
    expect(Mailchimp::Journeys).to receive(:new).with(
      user: partner,
      journey_name: 'direct_deposit_reminder_journey_pt1'
    ).and_return partner_mail_obj

    account.users.each do |user|
      expect(ActivityEvent).to receive(:create)
        .with(
          event: event_name,
          user: user,
          meta: {
            account_id: account.id,
            push_part: 'pt_2'
          }
        )
        .and_call_original
    end

    perform
  end

  it 'creates an activity event for accounts when their third deposit posts' do
    account.update(first_direct_deposit_at: nil)
    tx = create(:tran, account: account, amount_in_cents: 500_000)
    tx2 = create(:tran, account: account, amount_in_cents: 500_000)
    tx3 = create(:tran, account: account, amount_in_cents: 500_000)

    expect(account.notification_meta['direct_deposit_reminder_pt_3']).to be nil

    account.users.each do |user|
      expect(ActivityEvent).to receive(:create)
        .with(
          event: event_name,
          user: user,
          meta: {
            account_id: account.id,
            push_part: 'pt_3'
          }
        )
        .and_call_original
    end

    perform
    expect(
      account.reload.notification_meta['direct_deposit_reminder_pt_3']
    ).to_not be nil

    # additional runs should not send
    expect { perform }.to_not change(ActivityEvent, :count)
  end

  it 'creates an activity event for joint accounts funded 30 days ago' do
    account.update(
      initially_funded_at: 30.days.ago.beginning_of_day + 5.hours,
      account_type: 'joint'
    )

    account.users.each do |user|
      expect(ActivityEvent).to receive(:create)
        .with(
          event: event_name,
          user: user,
          meta: {
            account_id: account.id,
            push_part: 'pt_4'
          }
        )
        .and_call_original
    end
    perform
  end

  it 'creates an activity event for joint accounts funded 60 days ago' do
    account.update(initially_funded_at: 60.days.ago, account_type: 'joint')

    account.users.each do |user|
      expect(ActivityEvent).to receive(:create)
        .with(
          event: event_name,
          user: user,
          meta: {
            account_id: account.id,
            push_part: 'pt_5'
          }
        )
        .and_call_original
    end
    perform
  end

  context '45 day account application reminder' do
    it 'sends a reminder email to applicants on a not submitted account 45 days after creation' do
      user = create(:user, created_at: 45.days.ago)

      mail_obj =
        Mailchimp::Journeys.new(
          user: user,
          journey_name: 'application_not_yet_submitted_45days_vip_reminder'
        )

      expect(mail_obj).to receive(:process).and_call_original
      expect(Mailchimp::Journeys).to receive(:new).with(
        user: user,
        journey_name: 'application_not_yet_submitted_45days_vip_reminder'
      ).and_return mail_obj
      perform
    end

    it 'wont send the reminder email if the user has an account application' do
      user = create(:user, created_at: 45.days.ago)
      app =
        create(:account_application, bank_client: 'fbo', status: 'pending')
          .tap do |obj|
          obj.update(
            person_applications: [create(:person_application, user: user)]
          )
          obj
        end

      mail_obj =
        Mailchimp::Journeys.new(
          user: user,
          journey_name: 'application_not_yet_submitted_45days_vip_reminder'
        )
      expect(mail_obj).to_not receive(:process)

      perform
    end
  end

  it 'sends a reminder email to owners on an account 75 days after account open with no funding' do
    account.update(created_at: 75.days.ago.beginning_of_day)

    mail_obj =
      Mailchimp::Journeys.new(
        user: user,
        journey_name: 'direct_deposit_reminder_journey_pt4'
      )

    partner_mail_obj =
      Mailchimp::Journeys.new(
        user: partner,
        journey_name: 'direct_deposit_reminder_journey_pt4'
      )

    expect(mail_obj).to receive(:process).and_call_original
    expect(Mailchimp::Journeys).to receive(:new).with(
      user: user,
      journey_name: 'direct_deposit_reminder_journey_pt4'
    ).and_return mail_obj

    expect(partner_mail_obj).to receive(:process).and_call_original
    expect(Mailchimp::Journeys).to receive(:new).with(
      user: partner,
      journey_name: 'direct_deposit_reminder_journey_pt4'
    ).and_return partner_mail_obj
    perform
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
