module Webhooks
  class Mailgun
    attr_reader :record, :data, :log

    def initialize(record:)
      @record = record
      @data = OpenStruct.new(record.params)
    end

    def is_autoresponder?
      content.include?(
        'You should expect a response from us
        shortly'
      )
    end

    def content
      @content ||=
        data['body-plain'] || data['stripped-text'] || data['stripped-html']
    end

    def context
      data.from.include?('treasuryprime') ? 'tp' : 'lcb'
    end

    def process
      convo ? handle_convo_email : handle_orphan_email
      @log.update(archived_at: Time.now.utc) if is_autoresponder?
      record.update(processed_at: Time.now.utc)
    end

    def convo
      return @convo if @convo
      id_line = data.subject.match(/Zeta ID #\+?\d+/).to_s
      unless id_line.present?
        id_line = content.to_s.match(/Zeta ID #\+?\d+/).to_s
      end
      id = id_line.gsub('Zeta ID #', '').to_s.to_i
      @convo = Conversation.find_by(id: id)
    end

    def base_create_params
      {
        from: data.from,
        to: data['To'],
        delivered_at: Time.now.utc,
        subject: data.subject,
        content: content,
        direction: 'inbound',
        context: context
      }
    end

    def handle_convo_email
      root_email =
        convo.cx_emails.where(context: context).order(:created_at).first

      @log =
        CxEmail.create(
          base_create_params.merge(
            conversation_id: convo.id,
            root_email_id: convo.first_email(email: root_email)
          )
        )

      # ensure convo is available to support internally
      convo.update(code: Conversation::SUPPORT_CODE, helpdesk: true)
      @log.notify_zeta_of_convo_update
    end

    def handle_orphan_email
      @log = CxEmail.create(base_create_params)
      @log.notify_zeta_of_orphan
    end
  end
end

# {
#   "To"=>"support@cx.askzeta.com",
#   "Date"=>"Wed, 28 Oct 2020 18:43:11 -0400",
#   "From"=>"Kevin Hopkins <kevin@askzeta.com>",
#   "from"=>"Kevin Hopkins <kevin@askzeta.com>",
#   "token"=>"1817b06be8ce5928c9566d7cd9959724c8f2acfa27e35c3a56",
#   "action"=>"mailgun",
#   "sender"=>"kevin@askzeta.com",
#   "Subject"=>"Re: Kevin & Courtney - Email Testing - Oct 3, 2020 | Zeta ID 39",
#   "subject"=>"Re: Kevin & Courtney - Email Testing - Oct 3, 2020 | Zeta ID 39",
#   "Received"=>"from [192.168.0.13] ([71.51.173.38])        by smtp.gmail.com with ESMTPSA id g15sm394461qki.107.2020.10.28.15.43.12        for <support@cx.askzeta.com>        (version=TLS1_2 cipher=ECDHE-ECDSA-AES128-GCM-SHA256 bits=128/128);        Wed, 28 Oct 2020 15:43:12 -0700 (PDT)",
#   "X-Mailer"=>"Apple Mail (2.3608.80.23.2.2)",
#   "recipient"=>"support@cx.askzeta.com",
#   "signature"=>"5b20ef17d2a4fba862f5cc9d541886c68d45490d366db6963cb14ea245db425d",
#   "timestamp"=>"1603924994",
#   "Message-Id"=>"<371797AD-1AA2-409F-B563-61A2E1DE5109@askzeta.com>",
#   "References"=>"<20201028223648.1.477EBBEF0DA8587C@cx.askzeta.com>",
#   "X-Received"=>"by 2002:a05:6214:8c:: with SMTP id n12mr1747528qvr.11.1603924993089;        Wed, 28 Oct 2020 15:43:13 -0700 (PDT)",
#   "body-plain"=>"Ok awesome. Lets see how inbound now works!\r\n\r\n> On Oct 28, 2020, at 6:36 PM, support@cx.askzeta.com wrote:\r\n> \r\n> hey there friends, just a test of your friendly email system. Thanks! - Kevin Hopkins @ Zeta This message was automated from Zeta. Please ensure to reply to support@cx.askzeta.com for automated tracking.\r\n",
#   "controller"=>"webhooks",
#   "In-Reply-To"=>"<20201028223648.1.477EBBEF0DA8587C@cx.askzeta.com>",
#   "Return-Path"=>"<kevin@askzeta.com>",
#   "Content-Type"=>"text/plain; charset=\"us-ascii\"",
#   "Mime-Version"=>"1.0 (Mac OS X Mail 13.4 \\(3608.80.23.2.2\\))",
#   "stripped-html"=>"<p>Ok awesome. Lets see how inbound now works!</p>",
#   "stripped-text"=>"Ok awesome. Lets see how inbound now works!",
#   "Dkim-Signature"=>"v=1; a=rsa-sha256; c=relaxed/relaxed;        d=askzeta-com.20150623.gappssmtp.com; s=20150623;        h=from:content-transfer-encoding:mime-version:subject:date:references         :to:in-reply-to:message-id;        bh=PzFQkP4CiyWrmspkDEzW8/u9/xVDeRACbJePg0ErBGM=;        b=pt1fKvkaCAcxGAZ6qTXQhdF7cL2e5OeBsECce+ZMU6QciqQuiJnAR8tAAEblIMyl1O         aEM1RXk4qIKQZuZTZX/O3laZ8aCaF0whZPyXRFIwpRu8AcgyXvZYuLpPKeKsRkfjV5KU         kuNuwY3wecxEgfDZPaJYAZWFpkR0e1KQVUr6x6AroRMJtx0oqNNwJShnXTWJ34naQ1Er         agfkrJbrg3NnllCqixIwOs57osRn0datk+Z4Ut2VAvyXTRRofmc9Xytu/54SsdkAj6l3         NAIMC//RlHHY/UgMD+FwfByv3WNB7KMbnluLeiAeSE5AYZ4mhL7WFct7mvq8fDYDJQJh         kYcA==",
#   "X-Envelope-From"=>"<kevin@askzeta.com>",
#   "message-headers"=>"[[\"X-Mailgun-Incoming\", \"Yes\"], [\"X-Envelope-From\", \"<kevin@askzeta.com>\"], [\"Received\", \"from mail-qv1-f48.google.com (mail-qv1-f48.google.com [209.85.219.48]) by mxa.mailgun.org with ESMTP id 5f99f402.7f7db994b170-api-n12; Wed, 28 Oct 2020 22:43:14 -0000 (UTC)\"], [\"Received\", \"by mail-qv1-f48.google.com with SMTP id t6so602411qvz.4        for <support@cx.askzeta.com>; Wed, 28 Oct 2020 15:43:14 -0700 (PDT)\"], [\"Dkim-Signature\", \"v=1; a=rsa-sha256; c=relaxed/relaxed;        d=askzeta-com.20150623.gappssmtp.com; s=20150623;        h=from:content-transfer-encoding:mime-version:subject:date:references         :to:in-reply-to:message-id;        bh=PzFQkP4CiyWrmspkDEzW8/u9/xVDeRACbJePg0ErBGM=;        b=pt1fKvkaCAcxGAZ6qTXQhdF7cL2e5OeBsECce+ZMU6QciqQuiJnAR8tAAEblIMyl1O         aEM1RXk4qIKQZuZTZX/O3laZ8aCaF0whZPyXRFIwpRu8AcgyXvZYuLpPKeKsRkfjV5KU         kuNuwY3wecxEgfDZPaJYAZWFpkR0e1KQVUr6x6AroRMJtx0oqNNwJShnXTWJ34naQ1Er         agfkrJbrg3NnllCqixIwOs57osRn0datk+Z4Ut2VAvyXTRRofmc9Xytu/54SsdkAj6l3         NAIMC//RlHHY/UgMD+FwfByv3WNB7KMbnluLeiAeSE5AYZ4mhL7WFct7mvq8fDYDJQJh         kYcA==\"], [\"X-Google-Dkim-Signature\", \"v=1; a=rsa-sha256; c=relaxed/relaxed;        d=1e100.net; s=20161025;        h=x-gm-message-state:from:content-transfer-encoding:mime-version         :subject:date:references:to:in-reply-to:message-id;        bh=PzFQkP4CiyWrmspkDEzW8/u9/xVDeRACbJePg0ErBGM=;        b=TFoEBBCajd6XPkcnic5Z+fKJLr0CYILZkVpXSCr1+Kb8oljxfA2LatZzYC6Ew0xYeW         aGTJbULsuZpJGTRT0ItmyVtlPJBN3IGsGvI/HwDgMGxFGf/t9U7FPYgvBp985f+z8WAF         cdPUv1oI5mE4BcUyY21CCH87iTz9R1RygS/d4Vx9R78ek7PoeJBAB4kPQrEBohE77by4         yUEqXuFT1LBiyrYcf4ti4INDAwppQONMOTf/nCuwzh2gMdve+LwkvX3CrBIv495+k+Qj         rSBCgV12OFx0QZ/0UdzyHKMirZQmLQE+9q8BIMOyo2oNKr/cv8RP/+EH7w8RT9nLgGTC         ZbKw==\"], [\"X-Gm-Message-State\", \"AOAM531pOWg2mzSuRSCakZ1+zhoXfigYnJmNCaXgy2gvU9HycRWizLrw\\t/KxN0TKnpGWVLeYIoeHu72eDUemkIUcxZz/u\"], [\"X-Google-Smtp-Source\", \"ABdhPJzDaZVWNOBh6uNNiPI1zApL8A4r0RwtsOCYzOVZVO2CDWbQy+0SsaWOwJoKXYp3Nd1M5rsUdA==\"], [\"X-Received\", \"by 2002:a05:6214:8c:: with SMTP id n12mr1747528qvr.11.1603924993089;        Wed, 28 Oct 2020 15:43:13 -0700 (PDT)\"], [\"Return-Path\", \"<kevin@askzeta.com>\"], [\"Received\", \"from [192.168.0.13] ([71.51.173.38])        by smtp.gmail.com with ESMTPSA id g15sm394461qki.107.2020.10.28.15.43.12        for <support@cx.askzeta.com>        (version=TLS1_2 cipher=ECDHE-ECDSA-AES128-GCM-SHA256 bits=128/128);        Wed, 28 Oct 2020 15:43:12 -0700 (PDT)\"], [\"From\", \"Kevin Hopkins <kevin@askzeta.com>\"], [\"Content-Type\", \"text/plain; charset=\\\"us-ascii\\\"\"], [\"Content-Transfer-Encoding\", \"quoted-printable\"], [\"Mime-Version\", \"1.0 (Mac OS X Mail 13.4 \\\\(3608.80.23.2.2\\\\))\"], [\"Subject\", \"Re: Kevin & Courtney - Email Testing - Oct 3, 2020 | Zeta ID 39\"], [\"Date\", \"Wed, 28 Oct 2020 18:43:11 -0400\"], [\"References\", \"<20201028223648.1.477EBBEF0DA8587C@cx.askzeta.com>\"], [\"To\", \"support@cx.askzeta.com\"], [\"In-Reply-To\", \"<20201028223648.1.477EBBEF0DA8587C@cx.askzeta.com>\"], [\"Message-Id\", \"<371797AD-1AA2-409F-B563-61A2E1DE5109@askzeta.com>\"], [\"X-Mailer\", \"Apple Mail (2.3608.80.23.2.2)\"]]",
#   "X-Gm-Message-State"=>"AOAM531pOWg2mzSuRSCakZ1+zhoXfigYnJmNCaXgy2gvU9HycRWizLrw\t/KxN0TKnpGWVLeYIoeHu72eDUemkIUcxZz/u",
#   "X-Mailgun-Incoming"=>"Yes",
#   "X-Google-Smtp-Source"=>"ABdhPJzDaZVWNOBh6uNNiPI1zApL8A4r0RwtsOCYzOVZVO2CDWbQy+0SsaWOwJoKXYp3Nd1M5rsUdA==",
#   "X-Google-Dkim-Signature"=>"v=1; a=rsa-sha256; c=relaxed/relaxed;        d=1e100.net; s=20161025;        h=x-gm-message-state:from:content-transfer-encoding:mime-version         :subject:date:references:to:in-reply-to:message-id;        bh=PzFQkP4CiyWrmspkDEzW8/u9/xVDeRACbJePg0ErBGM=;        b=TFoEBBCajd6XPkcnic5Z+fKJLr0CYILZkVpXSCr1+Kb8oljxfA2LatZzYC6Ew0xYeW         aGTJbULsuZpJGTRT0ItmyVtlPJBN3IGsGvI/HwDgMGxFGf/t9U7FPYgvBp985f+z8WAF         cdPUv1oI5mE4BcUyY21CCH87iTz9R1RygS/d4Vx9R78ek7PoeJBAB4kPQrEBohE77by4         yUEqXuFT1LBiyrYcf4ti4INDAwppQONMOTf/nCuwzh2gMdve+LwkvX3CrBIv495+k+Qj         rSBCgV12OFx0QZ/0UdzyHKMirZQmLQE+9q8BIMOyo2oNKr/cv8RP/+EH7w8RT9nLgGTC         ZbKw==",
#   "Content-Transfer-Encoding"=>"quoted-printable"
# }
