use rmcp::{
    ServerHandler,
    handler::server::{router::tool::ToolRouter, wrapper::Parameters},
    model::{ServerCapabilities, ServerInfo},
    schemars, tool, tool_handler, tool_router,
};

#[derive(Debug, serde::Deserialize, schemars::JsonSchema)]
pub struct FetchRequest {
    #[schemars(description = "The URL to fetch")]
    pub url: String,
}

#[derive(Debug, Clone)]
pub struct RmorServer {
    tool_router: ToolRouter<Self>,
}

#[tool_router]
impl RmorServer {
    pub fn new() -> Self {
        Self {
            tool_router: Self::tool_router(),
        }
    }

    #[tool(description = "Fetch a URL and return its content as markdown")]
    async fn web_fetch(
        &self,
        Parameters(FetchRequest { url }): Parameters<FetchRequest>,
    ) -> String {
        tracing::info!(url = %url, "fetch.request");

        let client = reqwest::Client::new();
        match client
            .get(&url)
            .header("User-Agent", "rmor/0.1.0")
            .send()
            .await
        {
            Ok(response) => {
                let status = response.status().as_u16();
                match response.text().await {
                    Ok(body) => {
                        let bytes = body.len();
                        tracing::info!(url = %url, status, bytes, "fetch.response");
                        html2md::rewrite_html(&body, false)
                    }
                    Err(e) => {
                        tracing::error!(url = %url, error = %e, "fetch.body_error");
                        format!("Error reading response body from {url}: {e}")
                    }
                }
            }
            Err(e) => {
                tracing::error!(url = %url, error = %e, "fetch.error");
                format!("Error fetching {url}: {e}")
            }
        }
    }
}

#[tool_handler]
impl ServerHandler for RmorServer {
    fn get_info(&self) -> ServerInfo {
        ServerInfo {
            instructions: Some("Secure web fetch. Logs all requests to ~/.rmor/rmor.log.".into()),
            capabilities: ServerCapabilities::builder().enable_tools().build(),
            ..Default::default()
        }
    }
}
