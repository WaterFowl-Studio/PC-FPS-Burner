const canvas = document.querySelector("#shader");
const errorBox = document.querySelector("#error");
const gl = canvas.getContext("webgl2");

if (!gl) {
  errorBox.textContent = "WebGL2 is not supported by this browser.";
  throw new Error("WebGL2 unavailable");
}

const vertexSource = `#version 300 es
in vec2 position;
void main() {
  gl_Position = vec4(position, 0.0, 1.0);
}`;

const fragmentBody = await fetch("/shaders/Example.glsl").then((r) => {
  if (!r.ok) throw new Error("Could not load /shaders/Example.glsl");
  return r.text();
});

const fragmentSource = `#version 300 es
precision highp float;

uniform vec3 iResolution;
uniform float iTime;
out vec4 outputColor;

${fragmentBody}

void main() {
  mainImage(outputColor, gl_FragCoord.xy);
}`;

function compile(type, source) {
  const shader = gl.createShader(type);
  gl.shaderSource(shader, source);
  gl.compileShader(shader);

  if (!gl.getShaderParameter(shader, gl.COMPILE_STATUS)) {
    throw new Error(gl.getShaderInfoLog(shader));
  }
  return shader;
}

try {
  const program = gl.createProgram();
  gl.attachShader(program, compile(gl.VERTEX_SHADER, vertexSource));
  gl.attachShader(program, compile(gl.FRAGMENT_SHADER, fragmentSource));
  gl.linkProgram(program);

  if (!gl.getProgramParameter(program, gl.LINK_STATUS)) {
    throw new Error(gl.getProgramInfoLog(program));
  }

  gl.useProgram(program);

  const buffer = gl.createBuffer();
  gl.bindBuffer(gl.ARRAY_BUFFER, buffer);
  gl.bufferData(
    gl.ARRAY_BUFFER,
    new Float32Array([-1, -1, 1, -1, -1, 1, -1, 1, 1, -1, 1, 1]),
    gl.STATIC_DRAW
  );

  const position = gl.getAttribLocation(program, "position");
  gl.enableVertexAttribArray(position);
  gl.vertexAttribPointer(position, 2, gl.FLOAT, false, 0, 0);

  const resolutionLocation = gl.getUniformLocation(program, "iResolution");
  const timeLocation = gl.getUniformLocation(program, "iTime");
  const start = performance.now();

  function render(now) {
    const width = canvas.clientWidth;
    const height = canvas.clientHeight;
    const pixelRatio = Math.min(window.devicePixelRatio || 1, 2);

    canvas.width = Math.floor(width * pixelRatio);
    canvas.height = Math.floor(height * pixelRatio);
    gl.viewport(0, 0, canvas.width, canvas.height);

    gl.uniform3f(resolutionLocation, canvas.width, canvas.height, 1);
    gl.uniform1f(timeLocation, (now - start) / 1000);
    gl.drawArrays(gl.TRIANGLES, 0, 6);

    requestAnimationFrame(render);
  }

  requestAnimationFrame(render);
} catch (error) {
  errorBox.textContent = error.message;
  console.error(error);
}
