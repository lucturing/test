module Mailers
  class GenericMailer < Base
    include RouteHelper

    def render(args)
      if args.is_a?(String)
        ERB.new(file_content_for(args)).result(binding)
      else
        if args[:partial]
          sp = args[:partial].split('/')
          l = sp.length
          path = sp[0...l - 1]
          path << "_#{sp.last}"
          ERB.new(file_content_for(path.join('/'))).result(binding)
        else
          ''
        end
      end
    end

    def rendered(body)
      ERB.new(body).result(binding)
    end

    def cents_to_dollar_string(cents, no_symbol: false)
      dollar_amount = (cents.to_f / 100).ceil
      formatted = dollar_amount.to_s.reverse.gsub(/(\d{3})(?=\d)/, '\\1,').reverse
      if dollar_amount < 0
        "+ $" + formatted.gsub('-', '')
      elsif dollar_amount == 0
        "$0"
      else
        if no_symbol
          "$" + formatted
        else
          "- $" + formatted
        end
      end
    end

    def file_content_for(partial)
      File.read("#{Rails.root}/app/views/#{partial}.html.erb")
    end

    def content_lines
      raise NotImplementedError.new('content_lines must be implemented')
    end

    def preview_text
      raise NotImplementedError.new('preview_text must be implemented')
    end

    def footer_content
      raise NotImplementedError.new('footer_content must be implemented')
    end

    def cta_text
      raise NotImplementedError.new('cta_text must be implemented')
    end

    def cta_link
      raise NotImplementedError.new('cta_link must be implemented')
    end
  end
end
