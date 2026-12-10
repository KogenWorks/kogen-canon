1. Make the client take `plug: {Req.Test, MyClient}` from config in `config/test.exs`.
2. In the test: `Req.Test.stub(MyClient, fn conn -> Req.Test.json(conn, %{...}) end)`.
3. Error case: `Plug.Conn.send_resp(conn, 500, ...)` or `Req.Test.transport_error(conn, :timeout)`.
4. Tests stay `async: true`; stubs are per test process.
