require 'rails_helper'

RSpec.describe Mailers::WireMailerJob, type: :job do
  include ActiveJob::TestHelper
  let!(:user) { create :user, :with_partner, :with_account }
  let(:account) { user.accounts.first }
  let(:xfer) { create :transfer, :wire, creator: user, account: account }
  let(:params) { { transfer_id: xfer.id, event: event } }
  let(:perform) { described_class.new.perform(params) }
  let(:event) { :wire_created }

  it 'enqueues the job' do
    expect { described_class.perform_later(params) }.to have_enqueued_job(
        described_class
      )
      .once
      .on_queue('low')
  end

  context 'wire creation' do
    let(:event) { :wire_created }

    it 'delivers the right email to all account users' do
      expect { perform }.to change { EmailLog.count }.by(2)
      expect(EmailLog.last(2)).to contain_exactly(
        an_object_having_attributes(
          user: user,
          email: user.email,
          mailer_class: WireMailer.name,
          mailer: 'wire_created'
        ),
        an_object_having_attributes(
          user: user.partner,
          email: user.partner.email,
          mailer_class: WireMailer.name,
          mailer: 'wire_created'
        )
      )
    end
    it 'does not deliver the same email twice' do
      expect {
        perform
        perform
        perform
        perform
      }.to change { EmailLog.count }.by(2)
    end
  end

  context 'wire processed' do
    let(:event) { :wire_processed }

    it 'delivers the right email to all account users' do
      expect { perform }.to change { EmailLog.count }.by(2)
      expect(EmailLog.last(2)).to contain_exactly(
        an_object_having_attributes(
          user: user,
          email: user.email,
          mailer_class: WireMailer.name,
          mailer: 'wire_processed'
        ),
        an_object_having_attributes(
          user: user.partner,
          email: user.partner.email,
          mailer_class: WireMailer.name,
          mailer: 'wire_processed'
        )
      )
    end
    it 'does not deliver the same email twice' do
      expect {
        perform
        perform
        perform
        perform
      }.to change { EmailLog.count }.by(2)
    end
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
