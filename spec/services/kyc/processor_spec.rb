require 'rails_helper'

RSpec.describe Kyc::Processor do
  include ActiveJob::TestHelper

  let(:person_app) { create :person_application, user: create(:user) }
  let(:partner_app) do
    create :person_application,
           awaiting_documentation: false,
           user: create(:user)
  end

  let!(:account_app) do
    create(:account_application, status: 'manual_review').tap do |obj|
      obj.update(person_applications: [person_app, partner_app])
    end
  end
  let(:datum) do
    create :kyc_datum,
           :manual_review,
           person_application: person_app,
           outcome_reasons: ['Denied KYC', 'DOB Not Verified'],
           alloy_full: {}
  end
  subject { described_class.new(datum) }

  describe '#process' do
    context 'datum indicates denial' do
      let!(:datum) do
        create :kyc_datum,
               :denied,
               person_application: person_app,
               outcome_reasons: ['Denied KYC', 'DOB Not Verified'],
               alloy_full: {}
      end

      it 'marks the related user as denied' do
        expect { subject.process }.to change {
                                        person_app.user.reload.kyc_application_denied_at?
                                      }
          .from(false)
          .to(true)
      end
    end

    context 'datum indicates manual review' do
      before do
        allow_any_instance_of(Vault::Adapters::Box).to receive(:post)
          .and_return(build(:box_api_response, body: { url: 'a link!' }))
      end

      it 'marks the related person application as awaiting documentation' do
        expect(person_app.awaiting_documentation).to eq false
        subject.process
        expect(person_app.reload.awaiting_documentation).to eq true
      end

      it 'enqueues the notifier job' do
        Timecop.freeze do
          expect { subject.process }.to have_enqueued_job(Kyc::NotifierJob)
            .at(2.minutes.from_now)
            .with(account_application_id: account_app.id)
        end
      end

      context 'datum has already been processed' do
        before { datum.update!(processed_at: Time.current) }

        it 'does not create a documentation request' do
          expect { subject.process }.to_not(
            change { DocumentationRequest.count }
          )
        end
      end

      context 'request has already been sent' do
        let!(:existing_req) do
          create :documentation_request,
                 sent_at: 1.minutes.ago,
                 user: person_app.user,
                 source: person_app,
                 requested_documents:
                   [
                     Kyc::ManualReview::DocRequestCopyGenerator.new(kyc_datum: datum)
                                                               .email_copy
                   ],
                 internal_note:
                   "Automatically triggered by manual review for PersonApplication #{person_app.id}"
        end

        it 'does not enqueue the notifier job' do
          expect(Kyc::NotifierJob).to_not receive(:perform_later)
          subject.process
        end
      end
    end
  end
end
