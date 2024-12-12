require 'rails_helper'

RSpec.describe Kyc::ManualReview::Notifier do
  let(:person_app) do
    create :person_application,
           awaiting_documentation: true,
           user: create(:user),
           kyc_datum: datum
  end

  let!(:partner_app) do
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
           outcome_reasons: ['Denied KYC', 'DOB Not Verified']
  end

  subject { described_class.new(account_application: account_app) }

  describe '#process' do
    before do
      allow_any_instance_of(Vault::Adapters::Box).to receive(:post).and_return(
        build(:box_api_response, body: { url: 'a link!' })
      )
    end

    it 'creates a documentation request' do
      expect { subject.process }.to(change { DocumentationRequest.count }.by(1))

      expect(
        DocumentationRequest.find_by(source: person_app)
      ).to have_attributes(
        user: person_app.user,
        file_request_link: 'https://app.box.com/a link!',
        requested_documents: [Kyc::ManualReview::DocRequestCopyGenerator.new(kyc_datum: datum).email_copy],
        internal_note:
          "Automatically triggered by manual review for PersonApplication #{person_app.id}"
      )
    end

    it 'sends an email for documentation request' do
      mail_double = double('its a mail', deliver: :true)

      expect(DocumentationRequestMailer).to receive(:application_manual_review)
        .with(user: person_app.user, doc_req: a_kind_of(DocumentationRequest))
        .and_return(mail_double)

      expect(mail_double).to receive(:deliver)

      subject.process
      expect(account_app.manual_review_mailers_sent_at).to_not eq nil
    end

    it 'sends an email to the partner' do
      partner_mail_double = double('its a mail for the partner', deliver: :true)

      expect(DocumentationRequestMailer).to receive(:partner_manual_review)
        .with(user: partner_app.user, account_application: account_app)
        .and_return(partner_mail_double)

      expect(partner_mail_double).to receive(:deliver)

      subject.process
      expect(account_app.manual_review_mailers_sent_at).to_not eq nil
    end

    context 'notifying mailers have already been sent' do
      it 'does not create a documentation request' do
        account_app.update(manual_review_mailers_sent_at: 1.hours.ago)
        expect { subject.process }.to_not(change { DocumentationRequest.count })
      end
    end

    context 'nil outcome reasons' do
      let(:datum) { create :kyc_datum, :manual_review, outcome_reasons: nil }

      it 'creates a documentation request w/default requested docs' do
        expect { subject.process }.to(
          change { DocumentationRequest.count }.by(1)
        )

        expect(
          DocumentationRequest.find_by(source: person_app)
        ).to have_attributes(
          user: person_app.user,
          file_request_link: 'https://app.box.com/a link!',
          requested_documents: [
            <<~EOF.chomp
              <p>
                <strong>Please send us the documents below to review so we can complete your application:</strong>
                <ul>
                  <li>Government-issued ID (Driver's License, State ID)</li>
                 </ul>
               </p>
            EOF
          ],
          internal_note:
            "Automatically triggered by manual review for PersonApplication #{person_app.id}"
        )
      end
    end
  end
end
