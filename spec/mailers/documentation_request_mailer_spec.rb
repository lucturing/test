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
        'Zeta Joint Account Application Review - Documentation Needed'
      )
      expect(mail.to).to eq([doc_req.user.email])
      expect(mail.from).to eq(['vip@askzeta.com'])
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
        Hi #{doc_req.user.first_name},
        Looks like we need a little more documentation from you before we can open your Zeta Joint Account. Can you please send us the documents below for us to review? To protect your information, please DO NOT email us these documents! Instead, use  this secure link  to upload your documents. That way, we can all rest assured that your information is safe and sound.
        A picture of your dog
        Feel free to reply to this message if you need any help.
        Thank you, Zeta Concierge 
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
          'Zeta Personal Account Application Review - Documentation Needed'
        )
        expect(mail.to).to eq([doc_req.user.email])
        expect(mail.from).to eq(['vip@askzeta.com'])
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
          Hi #{doc_req.user.first_name},
          Looks like we need a little more documentation from you before we can open your Zeta Personal Account. Can you please send us the documents below for us to review? To protect your information, please DO NOT email us these documents! Instead, use  this secure link  to upload your documents. That way, we can all rest assured that your information is safe and sound.
          A picture of your dog
          Feel free to reply to this message if you need any help.
          Thank you, Zeta Concierge 
        BODY
      end
    end
  end
end
