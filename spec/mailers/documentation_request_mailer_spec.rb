require 'rails_helper'

RSpec.describe DocumentationRequestMailer, type: :mailer do
  describe '#application_manual_review' do
    let(:user) { create :user }
    let(:pa) { create :person_application, user: user }
    let!(:account_app) do
      create(:account_application, :joint).tap do |obj|
        obj.update(person_applications: [pa])
        obj
      end
    end
    let(:doc_req) do
      create :documentation_request,
             user: user,
             requested_documents: ['**A picture of your dog**'],
             file_request_link: 'www.cats.com',
             source: pa
    end
    let(:reminder) { false }
    let(:mail) do
      described_class.application_manual_review(
        user: user,
        doc_req: doc_req,
        reminder: reminder
      )
    end

    it 'renders the headers' do
      expect(mail.subject).to eq(
        'Zeta Application Review - Documentation Needed'
      )
      expect(mail.to).to eq([doc_req.user.email])
      expect(mail.from).to eq(['concierge@askzeta.com'])
    end

    it 'renders the copy' do
      body = Nokogiri.HTML(mail.body.encoded)
      paragraphs = body.search('#body-content p').to_a.join("\n")
      links = body.search('a').to_a
      expect(
        links.map { |l| { href: l.attr('href'), text: l.text.strip } }
      ).to include(
        { text: 'this secure link', href: 'www.cats.com' },
        { text: 'Upload documentation', href: 'www.cats.com' }
      )
      expect(paragraphs).to eq <<~BODY.chomp
        #{doc_req.user.first_name}, looks like we need a little more documentation from you before we can open your Zeta Joint Account. Please send us the documents below for us to review so we can complete your application. To protect your information, please DO NOT email us these documents. Instead, use this secure link to upload your documents so that your information is safe.
        Please include all of the documents below:
        A picture of your dog
        Feel free to reply to this message if you need any help.
        Cheers,Your Zeta Concierge
        Please do not reply to this email with your personal information
      BODY
    end

    context 'personal account' do
      let!(:account_app) do
        create(:account_application, account_type: 'individual').tap do |obj|
          obj.update(person_applications: [pa])
          obj
        end
      end

      it 'renders the headers' do
        expect(mail.subject).to eq(
          'Zeta Application Review - Documentation Needed'
        )
        expect(mail.to).to eq([doc_req.user.email])
        expect(mail.from).to eq(['concierge@askzeta.com'])
      end

      it 'renders the copy' do
        body = Nokogiri.HTML(mail.body.encoded)
        paragraphs = body.search('#body-content p').to_a.join("\n")
        links = body.search('a').to_a
        expect(
          links.map { |l| { href: l.attr('href'), text: l.text.strip } }
        ).to include(
          { text: 'this secure link', href: 'www.cats.com' },
          { text: 'Upload documentation', href: 'www.cats.com' }
        )
        expect(paragraphs).to eq <<~BODY.chomp
          #{doc_req.user.first_name}, looks like we need a little more documentation from you before we can open your Zeta Personal Account. Please send us the documents below for us to review so we can complete your application. To protect your information, please DO NOT email us these documents. Instead, use this secure link to upload your documents so that your information is safe.
          Please include all of the documents below:
          A picture of your dog
          Feel free to reply to this message if you need any help.
          Cheers,Your Zeta Concierge
          Please do not reply to this email with your personal information
        BODY
      end
    end
  end
end
