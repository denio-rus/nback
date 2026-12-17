# Replaces window.fetch in a system-test browser so that requests whose URL
# ends with /submit_result get a canned server answer. Every other request goes
# to the original fetch. Install it BEFORE the game ends (for example right
# after starting the game); a page reload removes the stub.
module ResultFetchStub
  def self.install(page, html:, status: 200)
    ok = (200..299).cover?(status)
    body = ok ? { html: html } : nil

    page.execute_script(<<~JS)
      (function () {
        const originalFetch = window.fetch.bind(window)
        const body = #{body.to_json}
        window.fetch = function (input, init) {
          const url = typeof input === "string" ? input : (input && input.url) || String(input)
          if (!url.endsWith("/submit_result")) return originalFetch(input, init)

          return Promise.resolve({
            ok: #{ok},
            status: #{status},
            json: function () {
              return body === null ? Promise.reject(new Error("no body")) : Promise.resolve(body)
            }
          })
        }
      })()
    JS
  end
end
